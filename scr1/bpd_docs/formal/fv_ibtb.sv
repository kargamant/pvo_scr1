// Formal miter for scr1_pipe_ibtb — BPU-FV-013, BPU-FV-012 (IBTB part)
// Independent reference model from verification_plan.md §7.2 / §2.4(6).
module fv_ibtb #(
    parameter int unsigned P_SIZE = 64
);
    localparam int unsigned IDX_W = $clog2(P_SIZE);
    localparam int unsigned XLEN  = 32;
    localparam int unsigned TAG_W = XLEN - (IDX_W + 1);

    logic                 clk;
    logic                 rst_n;
    logic [XLEN-1:0]      query_pc_i;
    logic                 hit_o;
    logic [XLEN-1:0]      target_o;
    logic                 upd_vd_i;
    logic [XLEN-1:0]      upd_pc_i;
    logic [XLEN-1:0]      upd_target_i;

    logic [P_SIZE-1:0]                 probe_valid_q;
    logic [P_SIZE-1:0][TAG_W-1:0]      probe_tag_q;
    logic [P_SIZE-1:0][XLEN-1:0]       probe_target_q;

    scr1_pipe_ibtb #(
        .SCR1_IBTB_SIZE  (P_SIZE),
        .SCR1_IBTB_IDX_W (IDX_W)
    ) dut (
        .clk              (clk           ),
        .rst_n            (rst_n         ),
        .ibtb_query_pc_i  (query_pc_i    ),
        .ibtb_hit_o       (hit_o         ),
        .ibtb_target_o    (target_o      ),
        .ibtb_upd_vd_i    (upd_vd_i      ),
        .ibtb_upd_pc_i    (upd_pc_i      ),
        .ibtb_upd_target_i(upd_target_i  )
    );

    // ------------------------------------------------------------------
    // Independent reference model (halfword-granular last-target cache)
    // ------------------------------------------------------------------
    logic [P_SIZE-1:0]            m_valid;
    logic [P_SIZE-1:0][TAG_W-1:0] m_tag;
    logic [P_SIZE-1:0][XLEN-1:0]  m_target;

    wire [IDX_W-1:0] q_idx = query_pc_i[IDX_W:1];
    wire [TAG_W-1:0] q_tag = query_pc_i[XLEN-1:IDX_W+1];
    wire [IDX_W-1:0] u_idx = upd_pc_i[IDX_W:1];
    wire [TAG_W-1:0] u_tag = upd_pc_i[XLEN-1:IDX_W+1];

    always_ff @(posedge clk, negedge rst_n) begin
        if (!rst_n) m_valid <= '0;
        else if (upd_vd_i) m_valid[u_idx] <= 1'b1;
    end
    always_ff @(posedge clk) begin
        if (upd_vd_i) begin
            m_tag[u_idx]    <= u_tag;
            m_target[u_idx] <= upd_target_i;
        end
    end

    wire m_hit    = m_valid[q_idx] && (m_tag[q_idx] == q_tag);
    wire [XLEN-1:0] m_target_o = m_target[q_idx];

    // ------------------------------------------------------------------
    // Reset / history
    // ------------------------------------------------------------------
    logic past_valid;
    initial past_valid = 1'b0;
    always @(posedge clk) past_valid <= 1'b1;
    always @(*) if (!past_valid) assume(!rst_n);

    logic rst_d;
    always @(posedge clk) rst_d <= !rst_n;

    logic prev_upd, prev_rst_n;
    logic [IDX_W-1:0] prev_u_idx;
    logic [TAG_W-1:0] prev_u_tag;
    logic [XLEN-1:0] prev_upd_target;
    logic [P_SIZE-1:0] prev_valid_vec;
    always @(posedge clk) begin
        prev_upd        <= upd_vd_i;
        prev_u_idx      <= u_idx;
        prev_u_tag      <= u_tag;
        prev_upd_target <= upd_target_i;
        prev_rst_n      <= rst_n;
        prev_valid_vec  <= probe_valid_q;
    end

    wire [P_SIZE-1:0] tag_eq, target_eq;
    genvar gi;
    generate
        for (gi = 0; gi < P_SIZE; gi = gi + 1) begin : g_cmp
            assign tag_eq[gi]    = (probe_tag_q[gi]    == m_tag[gi]);
            assign target_eq[gi] = (probe_target_q[gi] == m_target[gi]);
        end
    endgenerate

    // ------------------------------------------------------------------
    // Assertions
    // ------------------------------------------------------------------
    // FV-013: hit/tag/target/update equivalence with independent model.
    always @(posedge clk) begin
        if (past_valid && rst_n) begin
            assert (hit_o == m_hit);
            assert (hit_o == (probe_valid_q[q_idx] && (probe_tag_q[q_idx] == q_tag)));
            if (hit_o) begin
                assert (probe_valid_q[q_idx] && (probe_tag_q[q_idx] == q_tag));
                assert (target_o == m_target_o);
            end
            assert (target_o == probe_target_q[q_idx]);
            assert (probe_valid_q == m_valid);
            assert ((tag_eq    | ~m_valid) == {P_SIZE{1'b1}});
            assert ((target_eq | ~m_valid) == {P_SIZE{1'b1}});
        end
    end

    // update writes exactly the trained entry/fields; no write otherwise
    always @(posedge clk) begin
        if (past_valid && rst_n && prev_rst_n) begin
            if (prev_upd) begin
                assert (probe_valid_q[prev_u_idx] == 1'b1);
                assert (probe_tag_q[prev_u_idx]    == prev_u_tag);
                assert (probe_target_q[prev_u_idx] == prev_upd_target);
            end else begin
                assert (probe_valid_q == prev_valid_vec);
            end
        end
    end

    // no false hit under index (tag) alias: valid same-index entry with a
    // different tag must miss; a freshly trained tag must not hit another tag
    // at the same index
    always @(posedge clk) begin
        if (past_valid && rst_n) begin
            if (m_valid[q_idx] && (m_tag[q_idx] != q_tag))
                assert (!hit_o);
            if (prev_upd && prev_rst_n && (q_idx == prev_u_idx) && (q_tag != prev_u_tag))
                assert (!hit_o);
        end
    end

    // FV-012 (IBTB reset part): reset clears valid state; hit is 0.
    always @(posedge clk) begin
        if (past_valid && rst_d) begin
            assert (probe_valid_q == '0);
            assert (!hit_o);
            assert (m_valid == '0);
        end
    end

    // ------------------------------------------------------------------
    // Covers
    // ------------------------------------------------------------------
    always @(posedge clk) begin
        if (past_valid && rst_n) begin
            cover (hit_o);
            cover (m_valid[q_idx] && (m_tag[q_idx] != q_tag) && !hit_o); // tag alias miss
            cover (prev_upd && (q_idx == prev_u_idx) && (q_tag != prev_u_tag));
            cover (upd_vd_i && (upd_pc_i[1] == 1'b0)); // aligned halfword call-site
            cover (upd_vd_i && (upd_pc_i[1] == 1'b1)); // odd halfword call-site
            cover (probe_valid_q != '0);
            cover (hit_o && (q_idx == prev_u_idx) && (q_tag == prev_u_tag));
        end
        if (past_valid && rst_d) begin
            cover (hit_o == 1'b0);
        end
    end
endmodule
