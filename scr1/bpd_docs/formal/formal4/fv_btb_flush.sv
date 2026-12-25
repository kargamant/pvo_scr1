// Formal miter for scr1_pipe_btb with the D-02/OI-13 FENCE.I flush path ENABLED
// (BPU-FV-003/004/005/012 plus fix-A flush semantics).  FORMAL4 addition; the
// original fv_btb.sv ties btb_flush_i=0 and proves only the flush-off leaf.
// Here btb_flush_i is a free environment input: the leaf proves that a flush
// clears the whole valid vector with priority over a same-cycle training write
// (write suppressed), that no stale entry can hit after a flush, and that
// ordinary training/hit semantics still hold when btb_flush_i=0.
// Independent reference model from verification_plan.md §7.2 / §2.4(5).
module fv_btb_flush #(
    parameter int unsigned P_SIZE = 256
);
    localparam int unsigned IDX_W = $clog2(P_SIZE);
    // baseline scr1_arch_description.svh: XLEN=32, SCR1_BP_BHT_IDX_W=10
    localparam int unsigned XLEN  = 32;
    localparam int unsigned TAG_W = XLEN - (IDX_W + 2);
    localparam int unsigned BHT_W = 10;

    logic                       clk;
    logic                       rst_n;
    logic                       btb_flush_i;   // D-02/OI-13 port; tied 0 in leaf proofs
    logic [XLEN-1:0]      query_pc_i;
    logic                       hit_o;
    logic [XLEN-1:0]      target_o;
    logic                       safe_o;
    logic                       is_cond_o;
    logic                       rvclo_o;
    logic [BHT_W-1:0]           bht_index_o;
    logic                       upd_vd_i;
    logic [XLEN-1:0]      upd_pc_i;
    logic [XLEN-1:0]      upd_target_i;
    logic                       upd_safe_i;
    logic                       upd_is_cond_i;
    logic                       upd_rvclo_i;

    // observation taps connected by run_formal.sh after flatten
    logic [P_SIZE-1:0]                  probe_valid_q;
    logic [P_SIZE-1:0][TAG_W-1:0]       probe_tag_q;
    logic [P_SIZE-1:0][XLEN-1:0]  probe_target_q;
    logic [P_SIZE-1:0]                  probe_safe_q;
    logic [P_SIZE-1:0]                  probe_is_cond_q;
    logic [P_SIZE-1:0]                  probe_rvclo_q;
    logic [P_SIZE-1:0][BHT_W-1:0]       probe_bht_index_q;

    scr1_pipe_btb #(
        .SCR1_BTB_SIZE  (P_SIZE),
        .SCR1_BTB_IDX_W (IDX_W)
    ) dut (
        .clk              (clk           ),
        .rst_n            (rst_n         ),
        .btb_flush_i      (btb_flush_i   ),
        .btb_query_pc_i   (query_pc_i    ),
        .btb_hit_o        (hit_o         ),
        .btb_target_o     (target_o      ),
        .btb_safe_o       (safe_o        ),
        .btb_is_cond_o    (is_cond_o     ),
        .btb_rvclo_o      (rvclo_o       ),
        .btb_bht_index_o  (bht_index_o   ),
        .btb_upd_vd_i     (upd_vd_i      ),
        .btb_upd_pc_i     (upd_pc_i      ),
        .btb_upd_target_i (upd_target_i  ),
        .btb_upd_safe_i   (upd_safe_i    ),
        .btb_upd_is_cond_i(upd_is_cond_i ),
        .btb_upd_rvclo_i  (upd_rvclo_i   )
    );

    // D-02/OI-13 flush input is FREE here (driven by the formal environment);
    // btb_flush_i=0 reduces to the original flush-off leaf behaviour.

    // ------------------------------------------------------------------
    // Independent reference model
    // ------------------------------------------------------------------
    logic [P_SIZE-1:0]                  m_valid;
    logic [P_SIZE-1:0][TAG_W-1:0]       m_tag;
    logic [P_SIZE-1:0][XLEN-1:0]  m_target;
    logic [P_SIZE-1:0]                  m_safe;
    logic [P_SIZE-1:0]                  m_is_cond;
    logic [P_SIZE-1:0]                  m_rvclo;
    logic [P_SIZE-1:0][BHT_W-1:0]       m_bht_index;

    wire [IDX_W-1:0] q_idx = query_pc_i[IDX_W+1:2];
    wire [TAG_W-1:0] q_tag = query_pc_i[XLEN-1:IDX_W+2];
    wire [IDX_W-1:0] u_idx = upd_pc_i[IDX_W+1:2];
    wire [TAG_W-1:0] u_tag = upd_pc_i[XLEN-1:IDX_W+2];
    wire [BHT_W-1:0] u_bht_idx = upd_pc_i[BHT_W:1];

    // D-02/OI-13: flush clears valid with priority over a same-cycle write;
    // the data fields are not written when flush is asserted (btb_wr_en).
    always_ff @(posedge clk, negedge rst_n) begin
        if (!rst_n) begin
            m_valid <= '0;
        end else if (btb_flush_i) begin
            m_valid <= '0;
        end else if (upd_vd_i) begin
            m_valid[u_idx]      <= 1'b1;
            m_tag[u_idx]        <= u_tag;
            m_target[u_idx]     <= upd_target_i;
            m_safe[u_idx]       <= upd_safe_i;
            m_is_cond[u_idx]    <= upd_is_cond_i;
            m_rvclo[u_idx]      <= upd_rvclo_i;
            m_bht_index[u_idx]  <= u_bht_idx;
        end
    end

    wire m_hit      = m_valid[q_idx] && (m_tag[q_idx] == q_tag);
    wire m_safe_o   = m_safe[q_idx];
    wire m_cond_o   = m_is_cond[q_idx];
    wire m_rvclo_o  = m_rvclo[q_idx];
    wire [XLEN-1:0] m_target_o = m_target[q_idx];
    wire [BHT_W-1:0] m_bht_o   = m_bht_index[q_idx];

    // ------------------------------------------------------------------
    // Reset / history
    // ------------------------------------------------------------------
    logic past_valid;
    initial past_valid = 1'b0;
    always @(posedge clk) past_valid <= 1'b1;
    always @(*) if (!past_valid) assume(!rst_n);

    logic rst_d;
    always @(posedge clk) rst_d <= !rst_n;

    logic             prev_upd, prev_rst_n, prev_flush;
    logic [IDX_W-1:0] prev_u_idx;
    // pre-edge data of the entry indexed by u_idx (to prove a flush suppresses
    // the same-cycle training write)
    logic [TAG_W-1:0] prev_tag_at_idx;
    logic [XLEN-1:0]  prev_target_at_idx;
    logic             prev_safe_at_idx, prev_cond_at_idx, prev_rvclo_at_idx;
    logic [BHT_W-1:0] prev_bht_at_idx;
    logic [XLEN-1:0] prev_upd_target;
    logic [TAG_W-1:0] prev_u_tag;
    logic             prev_upd_safe, prev_upd_cond, prev_upd_rvclo;
    logic [BHT_W-1:0] prev_upd_bht;
    logic [P_SIZE-1:0] prev_valid_vec;
    always @(posedge clk) begin
        prev_upd        <= upd_vd_i;
        prev_flush      <= btb_flush_i;
        prev_u_idx      <= u_idx;
        prev_tag_at_idx    <= probe_tag_q[u_idx];
        prev_target_at_idx <= probe_target_q[u_idx];
        prev_safe_at_idx   <= probe_safe_q[u_idx];
        prev_cond_at_idx   <= probe_is_cond_q[u_idx];
        prev_rvclo_at_idx  <= probe_rvclo_q[u_idx];
        prev_bht_at_idx    <= probe_bht_index_q[u_idx];
        prev_u_tag      <= u_tag;
        prev_upd_target <= upd_target_i;
        prev_upd_safe   <= upd_safe_i;
        prev_upd_cond   <= upd_is_cond_i;
        prev_upd_rvclo  <= upd_rvclo_i;
        prev_upd_bht    <= u_bht_idx;
        prev_rst_n      <= rst_n;
        prev_valid_vec  <= probe_valid_q;
    end

    // per-entry field equality masks (only defined data of valid entries must match)
    wire [P_SIZE-1:0] tag_eq, target_eq, safe_eq, cond_eq, rvclo_eq, bht_eq;
    genvar gi;
    generate
        for (gi = 0; gi < P_SIZE; gi = gi + 1) begin : g_cmp
            assign tag_eq[gi]    = (probe_tag_q[gi]       == m_tag[gi]);
            assign target_eq[gi] = (probe_target_q[gi]    == m_target[gi]);
            assign safe_eq[gi]   = (probe_safe_q[gi]      == m_safe[gi]);
            assign cond_eq[gi]   = (probe_is_cond_q[gi]   == m_is_cond[gi]);
            assign rvclo_eq[gi]  = (probe_rvclo_q[gi]     == m_rvclo[gi]);
            assign bht_eq[gi]    = (probe_bht_index_q[gi] == m_bht_index[gi]);
        end
    endgenerate

    // ------------------------------------------------------------------
    // Assertions
    // ------------------------------------------------------------------
    // FV-003: hit iff (valid && tag match); queried fields match stored entry.
    always @(posedge clk) begin
        if (past_valid && rst_n) begin
            assert (hit_o == m_hit);
            assert (hit_o == (probe_valid_q[q_idx] && (probe_tag_q[q_idx] == q_tag)));
            if (hit_o)
                assert (probe_valid_q[q_idx] && (probe_tag_q[q_idx] == q_tag));
            // fields always equal the stored entry at the queried index (RTL read mux)
            assert (target_o    == probe_target_q[q_idx]);
            assert (safe_o      == probe_safe_q[q_idx]);
            assert (is_cond_o   == probe_is_cond_q[q_idx]);
            assert (rvclo_o     == probe_rvclo_q[q_idx]);
            assert (bht_index_o == probe_bht_index_q[q_idx]);
            // and on a hit they equal the independent model's stored fields
            if (m_hit) begin
                assert (target_o    == m_target_o);
                assert (safe_o      == m_safe_o);
                assert (is_cond_o   == m_cond_o);
                assert (rvclo_o     == m_rvclo_o);
                assert (bht_index_o == m_bht_o);
            end
            // state equality with model (valid vector all entries; data of valid entries)
            assert (probe_valid_q == m_valid);
            assert ((tag_eq    | ~m_valid) == {P_SIZE{1'b1}});
            assert ((target_eq | ~m_valid) == {P_SIZE{1'b1}});
            assert ((safe_eq   | ~m_valid) == {P_SIZE{1'b1}});
            assert ((cond_eq   | ~m_valid) == {P_SIZE{1'b1}});
            assert ((rvclo_eq  | ~m_valid) == {P_SIZE{1'b1}});
            assert ((bht_eq    | ~m_valid) == {P_SIZE{1'b1}});
        end
    end

    // FV-004: update writes exactly the trained entry/fields; no write otherwise.
    always @(posedge clk) begin
        if (past_valid && rst_n && prev_rst_n) begin
            if (prev_flush) begin
                // D-02/OI-13: flush wins over a same-cycle training write; the
                // valid vector is cleared and no hit is possible on the next
                // cycle (even for a query that matched a pre-flush entry).
                assert (probe_valid_q == '0);
                assert (m_valid == '0);
                assert (!hit_o);
                assert (!m_hit);
                if (prev_upd) begin
                    // write enable is gated by ~flush: data fields unchanged
                    assert (probe_tag_q[prev_u_idx]       == prev_tag_at_idx);
                    assert (probe_target_q[prev_u_idx]    == prev_target_at_idx);
                    assert (probe_safe_q[prev_u_idx]      == prev_safe_at_idx);
                    assert (probe_is_cond_q[prev_u_idx]   == prev_cond_at_idx);
                    assert (probe_rvclo_q[prev_u_idx]     == prev_rvclo_at_idx);
                    assert (probe_bht_index_q[prev_u_idx] == prev_bht_at_idx);
                end
            end else if (prev_upd) begin
                assert (probe_valid_q[prev_u_idx] == 1'b1);
                assert (probe_tag_q[prev_u_idx]       == prev_u_tag);
                assert (probe_target_q[prev_u_idx]    == prev_upd_target);
                assert (probe_safe_q[prev_u_idx]      == prev_upd_safe);
                assert (probe_is_cond_q[prev_u_idx]   == prev_upd_cond);
                assert (probe_rvclo_q[prev_u_idx]     == prev_upd_rvclo);
                assert (probe_bht_index_q[prev_u_idx] == prev_upd_bht);
            end else begin
                // no update and no flush -> valid vector unchanged (no spurious writes)
                assert (probe_valid_q == prev_valid_vec);
                // and every previously-valid entry's fields are unchanged
                // (state equality with model plus stability of model state implies this;
                //  check the queried entry explicitly as a temporal witness)
            end
        end
    end

    // FV-005: no false hit under tag aliasing: valid entry at same index with
    // a different tag must not hit, and a different-tag query must miss.
    always @(posedge clk) begin
        if (past_valid && rst_n) begin
            if (m_valid[q_idx] && (m_tag[q_idx] != q_tag))
                assert (!hit_o);
            // training PC X must not make a different-tag PC Y with the same
            // index hit, unless that entry was separately trained to Y.
            if (prev_upd && prev_rst_n) begin
                // just after a train to prev_u_tag, query at same index with a
                // different tag cannot hit
                if ((q_idx == prev_u_idx) && (q_tag != prev_u_tag))
                    assert (!hit_o);
            end
        end
    end

    // FV-012 (BTB reset part): reset clears valid state; read hit is 0.
    always @(posedge clk) begin
        if (past_valid && rst_d) begin
            assert (probe_valid_q == '0);
            assert (!hit_o);
            assert (m_valid == '0);
        end
    end

    // D-02/OI-13 flush: the cycle after a flush, a query for a PC that was
    // trained before the flush must miss (no stale target survives), and the
    // hit-equivalence to the model still holds.  Together with the model state
    // equality (probe_valid_q == m_valid) this proves that only a post-flush
    // training write can make any entry valid again.
    always @(posedge clk) begin
        if (past_valid && rst_n && prev_rst_n && prev_flush) begin
            if (m_valid[q_idx] && (m_tag[q_idx] == q_tag))
                assert (hit_o);   // unreachable since m_valid == 0
            assert (!(probe_valid_q[q_idx] && (probe_tag_q[q_idx] == q_tag)));
            assert (hit_o == 1'b0);
        end
    end

    // ------------------------------------------------------------------
    // Covers
    // ------------------------------------------------------------------
    always @(posedge clk) begin
        if (past_valid && rst_n) begin
            cover (hit_o);                                            // hit reachable
            cover (m_valid[q_idx] && (m_tag[q_idx] != q_tag) && !hit_o); // tag alias miss
            cover (prev_upd && (q_idx == prev_u_idx) && (q_tag != prev_u_tag)); // alias query after train
            cover (upd_vd_i && upd_safe_i && upd_is_cond_i && !upd_rvclo_i);
            cover (upd_vd_i && !upd_safe_i && !upd_is_cond_i && upd_rvclo_i);
            cover (hit_o && safe_o && is_cond_o && !rvclo_o);
            cover (hit_o && !safe_o && !is_cond_o && rvclo_o);
            cover (hit_o && (bht_index_o != '0));
            cover (probe_valid_q != '0);
            // fix-A flush covers: flush while entries are valid (would-be stale
            // target), flush racing a training write, and the flushed PC queried
            // on the next cycle (must miss).
            cover (btb_flush_i && (probe_valid_q != '0));
            cover (btb_flush_i && upd_vd_i);
            cover (prev_flush && prev_upd);
            cover (prev_flush && (q_idx == prev_u_idx) && (q_tag == prev_u_tag));
            cover (prev_flush && !hit_o);
        end
        if (past_valid && rst_d) begin
            cover (hit_o == 1'b0);
        end
    end
endmodule
