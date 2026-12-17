// Formal miter for scr1_pipe_bht — BPU-FV-001, BPU-FV-002, BPU-FV-012 (BHT part)
// Independent reference model written from verification_plan.md §7.2 / §2.4(4).
`include "scr1_arch_description.svh"

module fv_bht #(
    parameter int unsigned P_SIZE = 1024
);
    localparam int unsigned IDX_W = $clog2(P_SIZE);

    logic                     clk;
    logic                     rst_n;
    logic [IDX_W-1:0]         rindex_i;
    logic [IDX_W-1:0]         rindex2_i;
    logic                     upd_vd_i;
    logic [IDX_W-1:0]         upd_index_i;
    logic                     upd_taken_i;

    logic                     valid_o;
    logic                     taken_o;
    logic                     valid2_o;
    logic                     taken2_o;

    // observation taps: connected to DUT internal state by run_formal.sh (flatten+connect)
    logic [P_SIZE-1:0]        probe_valid_q;
    logic [P_SIZE-1:0][1:0]   probe_sat_q;

    scr1_pipe_bht #(
        .SCR1_BHT_SIZE  (P_SIZE),
        .SCR1_BHT_IDX_W (IDX_W)
    ) dut (
        .clk           (clk          ),
        .rst_n         (rst_n        ),
        .bht_rindex_i  (rindex_i     ),
        .bht_valid_o   (valid_o      ),
        .bht_taken_o   (taken_o      ),
        .bht_rindex2_i (rindex2_i    ),
        .bht_valid2_o  (valid2_o     ),
        .bht_taken2_o  (taken2_o     ),
        .bht_upd_vd_i  (upd_vd_i     ),
        .bht_upd_index_i(upd_index_i ),
        .bht_upd_taken_i(upd_taken_i )
    );

    // ------------------------------------------------------------------
    // Independent reference model (valid bit + 2-bit saturating counter)
    // ------------------------------------------------------------------
    logic [P_SIZE-1:0]       m_valid;
    logic [P_SIZE-1:0][1:0]  m_sat;

    wire [1:0] m_cur = m_sat[upd_index_i];
    wire       m_cur_valid = m_valid[upd_index_i];

    always_ff @(posedge clk, negedge rst_n) begin
        if (!rst_n) begin
            m_valid <= '0;
            m_sat   <= '0;
        end else if (upd_vd_i) begin
            m_valid[upd_index_i] <= 1'b1;
            if (!m_cur_valid)
                m_sat[upd_index_i] <= upd_taken_i ? 2'b10 : 2'b01;
            else if (upd_taken_i) begin
                if (m_cur != 2'b11) m_sat[upd_index_i] <= m_cur + 2'b01;
            end else begin
                if (m_cur != 2'b00) m_sat[upd_index_i] <= m_cur - 2'b01;
            end
        end
    end

    wire m_valid_o  = m_valid[rindex_i];
    wire m_taken_o  = m_sat[rindex_i][1];
    wire m_valid2_o = m_valid[rindex2_i];
    wire m_taken2_o = m_sat[rindex2_i][1];

    // ------------------------------------------------------------------
    // Reset/start and history qualification (the ONLY assumption: initial reset)
    // ------------------------------------------------------------------
    logic past_valid;
    initial past_valid = 1'b0;
    always @(posedge clk) past_valid <= 1'b1;
    always @(*) if (!past_valid) assume(!rst_n);

    logic rst_d;
    always @(posedge clk) rst_d <= !rst_n;

    // sampled pre-edge state for explicit saturation / warm-start / sticky checks
    logic             prev_upd, prev_taken, prev_valid_at_idx, prev_rst_n;
    logic [IDX_W-1:0] prev_idx;
    logic [1:0]       prev_sat;
    logic [P_SIZE-1:0] prev_valid_vec;
    always @(posedge clk) begin
        prev_upd         <= upd_vd_i;
        prev_taken       <= upd_taken_i;
        prev_idx         <= upd_index_i;
        prev_valid_at_idx <= probe_valid_q[upd_index_i];
        prev_sat         <= probe_sat_q[upd_index_i];
        prev_rst_n       <= rst_n;
        prev_valid_vec   <= probe_valid_q;
    end

    // ------------------------------------------------------------------
    // Assertions
    // ------------------------------------------------------------------
    // FV-001: outputs and full state equal the independent model for arbitrary
    // read/update sequences, both read ports.
    always @(posedge clk) begin
        if (past_valid && rst_n) begin
            assert (probe_valid_q == m_valid);
            assert (probe_sat_q   == m_sat);
            assert (valid_o     == m_valid_o);
            assert (taken_o     == m_taken_o);
            assert (valid2_o    == m_valid2_o);
            assert (taken2_o    == m_taken2_o);
            // read outputs are exactly the addressed entry
            assert (valid_o  == probe_valid_q[rindex_i]);
            assert (taken_o  == probe_sat_q[rindex_i][1]);
            assert (valid2_o == probe_valid_q[rindex2_i]);
            assert (taken2_o == probe_sat_q[rindex2_i][1]);
        end
    end

    // FV-002: saturation, first-update warm start, valid sticky until reset.
    always @(posedge clk) begin
        if (past_valid && rst_n && prev_rst_n && prev_upd) begin
            // first observation of an untrained entry sets weak state per outcome
            if (!prev_valid_at_idx) begin
                assert (probe_valid_q[prev_idx] == 1'b1);
                assert (probe_sat_q[prev_idx] == (prev_taken ? 2'b10 : 2'b01));
            end
            // saturation at 11 under taken, at 00 under not-taken
            if (prev_valid_at_idx && prev_taken && prev_sat == 2'b11)
                assert (probe_sat_q[prev_idx] == 2'b11);
            if (prev_valid_at_idx && !prev_taken && prev_sat == 2'b00)
                assert (probe_sat_q[prev_idx] == 2'b00);
            // normal +/-1 step (no wrap)
            if (prev_valid_at_idx && prev_taken && prev_sat != 2'b11)
                assert (probe_sat_q[prev_idx] == prev_sat + 2'b01);
            if (prev_valid_at_idx && !prev_taken && prev_sat != 2'b00)
                assert (probe_sat_q[prev_idx] == prev_sat - 2'b01);
            // a non-first update without direction change of counter? n/a
        end
    end

    always @(posedge clk) begin
        if (past_valid && rst_n && prev_rst_n) begin
            // valid bits are sticky (never cleared except by reset)
            assert ((probe_valid_q & prev_valid_vec) == prev_valid_vec);
        end
    end

    // FV-012 (BHT reset part): one cycle after reset, all valid/sat are zero and
    // both read ports report invalid.
    always @(posedge clk) begin
        if (past_valid && rst_d) begin
            assert (probe_valid_q == '0);
            assert (probe_sat_q   == '0);
            assert (!valid_o && !valid2_o);
            assert (!m_valid_o && !m_valid2_o);
        end
    end

    // ------------------------------------------------------------------
    // Covers (vacuity / reachability under the same assumptions)
    // ------------------------------------------------------------------
    always @(posedge clk) begin
        if (past_valid && rst_n) begin
            cover (probe_valid_q[0] && probe_sat_q[0] == 2'b10);       // first taken
            cover (probe_valid_q[0] && probe_sat_q[0] == 2'b01);       // first not-taken
            cover (probe_valid_q[0] && probe_sat_q[0] == 2'b11);       // saturated taken
            cover (probe_valid_q[0] && probe_sat_q[0] == 2'b00);       // saturated not-taken
            cover (probe_valid_q[0] && probe_sat_q[0] == 2'b10 && upd_vd_i && upd_index_i == 0 && !upd_taken_i); // step down from 10
            cover (probe_valid_q[0] && probe_sat_q[0] == 2'b01 && upd_vd_i && upd_index_i == 0 && upd_taken_i);  // step up from 01
            cover (valid_o && !valid2_o);                          // two ports differ
            cover (valid_o && valid2_o && (taken_o != taken2_o));
            cover (probe_valid_q != '0 && upd_vd_i && !probe_valid_q[upd_index_i]); // first observation
        end
        if (past_valid && rst_d) begin
            cover (1'b1);                                          // reset state reached
        end
        if (past_valid && rst_n && past_valid) begin
            cover (probe_valid_q != '0 && rst_n);                    // trained state reached
        end
    end
endmodule
