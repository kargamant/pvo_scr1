// Formal miter for scr1_pipe_ras — BPU-FV-006, BPU-FV-012 (RAS part)
// Independent reference model from verification_plan.md §7.2 / §2.4(8) / A-05.
// NOTE: run_formal.sh uses rtl_prepare.py to flatten the packed-struct array
// (Yosys 0.71 limitation) and a RAS include copy without the unit-scope
// SCR1_RAS_DEPTH parameter (it shadows the module parameter of the same name
// in Yosys 0.71; see REPORT.md section 6); the stack policy is untouched.
// P_DEPTH is a real parameter of the DUT: 2, 4 and 8 are all elaborated and
// proven by run_formal.sh.
module fv_ras #(
    parameter int unsigned P_DEPTH = 4
);
    localparam int unsigned XLEN = 32;

    logic                  clk;
    logic                  rst_n;
    logic                  flush_i;
    logic                  push_i;
    logic                  pop_i;
    logic [XLEN-1:0]       data_i;
    logic                  valid_o;
    logic [XLEN-1:0]       data_o;

    logic [P_DEPTH-1:0]              probe_valid_q;
    logic [P_DEPTH-1:0][XLEN-1:0]    probe_ra_q;

    scr1_pipe_ras #(
        .SCR1_RAS_DEPTH (P_DEPTH)
    ) dut (
        .clk         (clk        ),
        .rst_n       (rst_n      ),
        .ras_flush_i (flush_i    ),
        .ras_push_i  (push_i     ),
        .ras_pop_i   (pop_i      ),
        .ras_data_i  (data_i     ),
        .ras_valid_o (valid_o    ),
        .ras_data_o  (data_o     )
    );

    // ------------------------------------------------------------------
    // Independent reference model: stack_q[0] is top of stack
    // ------------------------------------------------------------------
    logic [P_DEPTH-1:0]           m_valid;
    logic [P_DEPTH-1:0][XLEN-1:0] m_ra;
    integer k;

    always_ff @(posedge clk, negedge rst_n) begin
        if (!rst_n) begin
            m_valid <= '0;
            m_ra    <= '0;
        end else if (flush_i) begin
            m_valid <= '0;
            m_ra    <= '0;
        end else if (push_i && pop_i) begin
            // simultaneous push+pop: replace top only
            m_valid[0] <= 1'b1;
            m_ra[0]    <= data_i;
        end else if (push_i) begin
            // push: old entries shift down; bottom (oldest) dropped on overflow
            m_valid[0] <= 1'b1;
            m_ra[0]    <= data_i;
            for (k = 1; k < P_DEPTH; k = k + 1) begin
                m_valid[k] <= m_valid[k-1];
                m_ra[k]    <= m_ra[k-1];
            end
        end else if (pop_i) begin
            // pop: old entries shift up; bottom becomes invalid/zero (underflow:
            // popping an empty stack shifts zeros and leaves top invalid)
            for (k = 0; k < P_DEPTH-1; k = k + 1) begin
                m_valid[k] <= m_valid[k+1];
                m_ra[k]    <= m_ra[k+1];
            end
            m_valid[P_DEPTH-1] <= 1'b0;
            m_ra[P_DEPTH-1]    <= '0;
        end
    end

    // ------------------------------------------------------------------
    // Reset / history
    // ------------------------------------------------------------------
    logic past_valid;
    initial past_valid = 1'b0;
    always @(posedge clk) past_valid <= 1'b1;
    always @(*) if (!past_valid) assume(!rst_n);

    logic rst_d;
    always @(posedge clk) rst_d <= !rst_n;

    logic prev_flush, prev_push, prev_pop, prev_rst_n;
    logic [XLEN-1:0] prev_data;
    logic [P_DEPTH-1:0] prev_full;
    logic [P_DEPTH-1:0] prev_valid_vec;
    logic prev_valid_any;
    always @(posedge clk) begin
        prev_flush <= flush_i;
        prev_push  <= push_i;
        prev_pop   <= pop_i;
        prev_data  <= data_i;
        prev_rst_n <= rst_n;
        prev_full  <= &probe_valid_q;
        prev_valid_vec <= probe_valid_q;
        prev_valid_any <= |probe_valid_q;
    end

    // capture of pre-edge values used by the explicit temporal checks

    // ------------------------------------------------------------------
    // Assertions
    // ------------------------------------------------------------------
    // FV-006: outputs and full stack state equal the independent model.
    always @(posedge clk) begin
        if (past_valid && rst_n) begin
            assert (probe_valid_q == m_valid);
            assert (probe_ra_q    == m_ra);
            assert (valid_o == m_valid[0]);
            assert (data_o  == m_ra[0]);
            assert (valid_o == probe_valid_q[0]);
            assert (data_o  == probe_ra_q[0]);
        end
    end

    // Explicit policy checks on the observed top (independent of model state)
    always @(posedge clk) begin
        if (past_valid && rst_n && prev_rst_n) begin
            if (prev_flush) begin
                assert (probe_valid_q == '0);
                assert (probe_ra_q == '0);
            end else if (prev_push && prev_pop) begin
                assert (probe_valid_q[0] && (probe_ra_q[0] == prev_data));
                assert (probe_valid_q[P_DEPTH-1:1] == prev_valid_vec[P_DEPTH-1:1]);
            end else if (prev_push) begin
                assert (probe_valid_q[0] && (probe_ra_q[0] == prev_data));
                if (prev_full)
                    assert (probe_valid_q == {P_DEPTH{1'b1}}); // overflow keeps all valid
            end else if (prev_pop) begin
                assert (probe_valid_q[P_DEPTH-1] == 1'b0);
                assert (probe_ra_q[P_DEPTH-1] == '0);
                if (!prev_valid_any)
                    assert (!probe_valid_q[0]);                // underflow on empty
            end
        end
    end

    // FV-012 (RAS reset part): reset clears the whole stack and top valid.
    always @(posedge clk) begin
        if (past_valid && rst_d) begin
            assert (probe_valid_q == '0);
            assert (probe_ra_q    == '0);
            assert (!valid_o);
            assert (m_valid == '0);
        end
    end

    // ------------------------------------------------------------------
    // Covers
    // ------------------------------------------------------------------
    always @(posedge clk) begin
        if (past_valid && rst_n) begin
            cover (valid_o && (data_o != '0));                 // push with data
            cover (prev_push && !prev_pop && (probe_ra_q[0] == prev_data)); // push top
            cover (prev_pop && !prev_push && valid_o);          // pop to valid entry
            cover (prev_pop && !prev_push && !prev_valid_any);  // pop on empty
            cover (prev_push && prev_pop);                      // simultaneous push+pop
            cover (prev_full && prev_push);                     // overflow push
            cover (prev_flush && (probe_valid_q == '0));        // flush clears
            cover (valid_o && probe_valid_q[P_DEPTH-1]);        // full stack
            cover (probe_valid_q == '0 && prev_pop);            // stack emptied
        end
        if (past_valid && rst_d) begin
            cover (!valid_o && (probe_valid_q == '0));
        end
    end
endmodule
