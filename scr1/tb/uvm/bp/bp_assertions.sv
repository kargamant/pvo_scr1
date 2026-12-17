// bp_assertions.sv - L1 SVA assertion set for the predictor leaf blocks (plan §6.2).
//
// Covers BPU-A-001..A-011, A-019, A-031, A-032 at the block boundary (tb_bp_top).
// All observations are passive: bp_if carries the stimulus/response signals and
// bp_state_if exposes the flattened predictor tables.  RTL is not modified.
//
// Every assertion has a paired cover property and a procedural hit counter; the
// counters are printed in the final summary because xsim 2023.2 does not report
// cover-property action blocks.  An assertion failure calls $error and increments
// the failure count, and the run scripts treat a non-zero BPU_SVA_SUMMARY as FAIL.
`include "scr1_arch_description.svh"

module bp_assertions (
    input logic   clk,
    bp_if         bp,
    bp_state_if   state
);

    localparam int BHT_SIZE  = SCR1_BP_BHT_SIZE;
    localparam int BHT_IW    = SCR1_BP_BHT_IDX_W;
    localparam int BTB_SIZE  = SCR1_BP_BTB_SIZE;
    localparam int BTB_IW    = SCR1_BP_BTB_IDX_W;
    localparam int BTB_TW    = `SCR1_XLEN - (BTB_IW + 2);
    localparam int IBTB_SIZE = SCR1_BP_IBTB_SIZE;
    localparam int IBTB_IW   = SCR1_BP_IBTB_IDX_W;
    localparam int IBTB_TW   = `SCR1_XLEN - (IBTB_IW + 1);
    localparam int RAS_D     = SCR1_RAS_DEPTH;

    // ------------------------------------------------------------------ index/tag view
    // Read/train indices and tags follow the specification (plan §2.4, §2.5):
    //   BHT  index  = PC[IDX:1]
    //   BTB  index  = PC[IDX+1:2],  tag = PC[31:IDX+2]
    //   IBTB index  = PC[IDX:1],    tag = PC[31:IDX+1]   (halfword granular)
    wire [BHT_IW-1:0]  bht_ridx  = bp.bht_rindex[BHT_IW-1:0];
    wire [BHT_IW-1:0]  bht_ridx2 = bp.bht_rindex2[BHT_IW-1:0];
    wire [BHT_IW-1:0]  bht_uidx  = bp.bht_upd_index[BHT_IW-1:0];

    wire [BTB_IW-1:0]  btb_ridx  = bp.btb_query_pc[BTB_IW+1:2];
    wire [31:0]        btb_rtag  = bp.btb_query_pc >> (BTB_IW + 2);
    wire [BTB_IW-1:0]  btb_widx  = bp.btb_upd_pc[BTB_IW+1:2];
    wire [31:0]        btb_wtag  = bp.btb_upd_pc >> (BTB_IW + 2);
    wire [31:0]        btb_wbht  = {{(32-BHT_IW){1'b0}}, bp.btb_upd_pc[BHT_IW:1]};
    wire               btb_rhit_exp = state.btb_valid[btb_ridx] &&
                                      (state.btb_tag[btb_ridx] == btb_rtag);

    wire [IBTB_IW-1:0] ibtb_ridx = bp.ibtb_query_pc[IBTB_IW:1];
    wire [31:0]        ibtb_rtag = bp.ibtb_query_pc >> (IBTB_IW + 1);
    wire [IBTB_IW-1:0] ibtb_widx = bp.ibtb_upd_pc[IBTB_IW:1];
    wire [31:0]        ibtb_wtag = bp.ibtb_upd_pc >> (IBTB_IW + 1);
    wire               ibtb_rhit_exp = state.ibtb_valid[ibtb_ridx] &&
                                       (state.ibtb_tag[ibtb_ridx] == ibtb_rtag);

    // ------------------------------------------------------------------ bookkeeping
    logic        prev_rst_n = 1'b0;
    int unsigned cov_l1  [0:36];
    int unsigned fail_l1 [0:36];
    int unsigned total_fail = 0;
    int unsigned cov_a019_push, cov_a019_pop, cov_a019_pushpop;
    int unsigned cov_a019_pop_empty, cov_a019_flush, cov_a019_overflow;
    int unsigned cov_a006_sat11, cov_a006_sat00;
    int unsigned cov_a008_taken, cov_a008_nt;
    int unsigned cov_a009_tag_miss;
    int unsigned cov_a031_halfword, cov_a031_tag_miss;

    // Helper expressions reused by SVA and hit counters.
    wire bht_upd_sat11 = bp.bht_upd_vd && state.bht_valid[bht_uidx] &&  bp.bht_upd_taken && (state.bht_sat[bht_uidx] == 2'b11);
    wire bht_upd_sat00 = bp.bht_upd_vd && state.bht_valid[bht_uidx] && !bp.bht_upd_taken && (state.bht_sat[bht_uidx] == 2'b00);
    wire bht_first_upd = bp.bht_upd_vd && !state.bht_valid[bht_uidx];
    wire ras_any_op    = bp.ras_push || bp.ras_pop || bp.ras_flush;
    wire ras_push_only = bp.ras_push && !bp.ras_pop && !bp.ras_flush;
    wire ras_pop_only  = bp.ras_pop  && !bp.ras_push && !bp.ras_flush;
    wire ras_pushpop   = bp.ras_push &&  bp.ras_pop && !bp.ras_flush;
    wire ras_full      = &state.ras_valid[RAS_D-1:0];
    wire ras_empty     = (state.ras_valid[RAS_D-1:0] == '0);

    // Known-output checks (A-004): unconditional flags always known; data fields
    // checked when the corresponding valid/hit qualifies them (uninitialised
    // table payload is gated by valid, plan §2.8 A-04).
    wire known_bht = !$isunknown({bp.bht_valid, bp.bht_taken, bp.bht_valid2, bp.bht_taken2});
    wire known_btb = !$isunknown(bp.btb_hit) &&
                     (!bp.btb_hit || !$isunknown({bp.btb_target, bp.btb_safe,
                                                  bp.btb_is_cond, bp.btb_rvclo,
                                                  bp.btb_bht_index}));
    wire known_ibtb = !$isunknown(bp.ibtb_hit) &&
                      (!bp.ibtb_hit || !$isunknown(bp.ibtb_target));
    wire known_ras = !$isunknown(bp.ras_valid) &&
                     (!bp.ras_valid || !$isunknown(bp.ras_data_o));
    wire known_btf = !$isunknown({bp.btf_predict_taken, bp.btf_is_branch}) &&
                     (!bp.btf_vd || !$isunknown(bp.btf_predict_pc));
    wire all_known = known_bht && known_btb && known_ibtb && known_ras && known_btf;


    // RAS policy helpers (element-wise, parameterised by RAS_DEPTH).
    // Kept as functions because xsim 2023.2 mishandles $past() of a slice of a
    // packed 2-D array; passing the full array to $past() is reliable.
    function automatic logic ras_push_valid_ok(input logic [7:0] cur, input logic [7:0] prev);
        logic ok; ok = 1'b1;
        for (int i = 1; i < RAS_D; i++) ok = ok && (cur[i] === prev[i-1]);
        return ok;
    endfunction
    function automatic logic ras_push_ra_ok(input logic [7:0][31:0] cur, input logic [7:0][31:0] prev);
        logic ok; ok = 1'b1;
        for (int i = 1; i < RAS_D; i++) ok = ok && (cur[i] === prev[i-1]);
        return ok;
    endfunction
    function automatic logic ras_pop_valid_ok(input logic [7:0] cur, input logic [7:0] prev);
        logic ok; ok = 1'b1;
        for (int i = 0; i < RAS_D-1; i++) ok = ok && (cur[i] === prev[i+1]);
        ok = ok && (cur[RAS_D-1] === 1'b0);
        return ok;
    endfunction
    function automatic logic ras_pop_ra_ok(input logic [7:0][31:0] cur, input logic [7:0][31:0] prev);
        logic ok; ok = 1'b1;
        for (int i = 0; i < RAS_D-1; i++) ok = ok && (cur[i] === prev[i+1]);
        ok = ok && (cur[RAS_D-1] === 32'd0);
        return ok;
    endfunction
    function automatic logic ras_rest_ok_valid(input logic [7:0] cur, input logic [7:0] prev);
        logic ok; ok = 1'b1;
        for (int i = 1; i < RAS_D; i++) ok = ok && (cur[i] === prev[i]);
        return ok;
    endfunction
    function automatic logic ras_rest_ok_ra(input logic [7:0][31:0] cur, input logic [7:0][31:0] prev);
        logic ok; ok = 1'b1;
        for (int i = 1; i < RAS_D; i++) ok = ok && (cur[i] === prev[i]);
        return ok;
    endfunction

    // ================================================================== BPU-A-001
    // BPU-A-001: after reset release, BHT valid outputs are 0.
    property p_bpu_a_001_bht_reset_valid;
        @(posedge clk) disable iff (!bp.rst_n)
        $past(!bp.rst_n) |-> ((state.bht_valid == '0) &&
                              (bp.bht_valid === 1'b0) && (bp.bht_valid2 === 1'b0));
    endproperty
    ap_bpu_a_001: assert property (p_bpu_a_001_bht_reset_valid)
        else begin fail_l1[1]++; total_fail++;
            $error("BPU-A-001: BHT valid not clear after reset release"); end
    cp_bpu_a_001: cover property (@(posedge clk) disable iff (!bp.rst_n) $past(!bp.rst_n));

    // ================================================================== BPU-A-002
    // BPU-A-002: after reset release, BTB hit is 0.
    property p_bpu_a_002_btb_reset_hit;
        @(posedge clk) disable iff (!bp.rst_n)
        $past(!bp.rst_n) |-> ((state.btb_valid == '0) && (bp.btb_hit === 1'b0));
    endproperty
    ap_bpu_a_002: assert property (p_bpu_a_002_btb_reset_hit)
        else begin fail_l1[2]++; total_fail++;
            $error("BPU-A-002: BTB hit/valid not clear after reset release"); end
    cp_bpu_a_002: cover property (@(posedge clk) disable iff (!bp.rst_n) $past(!bp.rst_n));

    // ================================================================== BPU-A-003
    // BPU-A-003: after reset release, RAS valid is 0.
    property p_bpu_a_003_ras_reset_valid;
        @(posedge clk) disable iff (!bp.rst_n)
        $past(!bp.rst_n) |-> ((state.ras_valid == '0) &&
                              (bp.ras_valid === 1'b0) && (bp.ras_data_o === '0));
    endproperty
    ap_bpu_a_003: assert property (p_bpu_a_003_ras_reset_valid)
        else begin fail_l1[3]++; total_fail++;
            $error("BPU-A-003: RAS valid/top not clear after reset release"); end
    cp_bpu_a_003: cover property (@(posedge clk) disable iff (!bp.rst_n) $past(!bp.rst_n));

    // ================================================================== BPU-A-004
    // BPU-A-004: all predictor outputs are known (no X/Z) after reset and when valid.
    property p_bpu_a_004_outputs_known;
        @(posedge clk) disable iff (!bp.rst_n)
        all_known;
    endproperty
    ap_bpu_a_004: assert property (p_bpu_a_004_outputs_known)
        else begin fail_l1[4]++; total_fail++;
            $error("BPU-A-004: X/Z on predictor outputs"); end
    cp_bpu_a_004: cover property (@(posedge clk) disable iff (!bp.rst_n)
        (bp.btb_hit || bp.ibtb_hit || bp.ras_valid || bp.bht_valid || bp.bht_valid2) && all_known);

    // ================================================================== BPU-A-005
    // BPU-A-005: BHT valid is sticky until reset (no valid bit ever clears except reset);
    //            boundary outputs agree with the stored valid bits.
    property p_bpu_a_005_bht_valid_sticky;
        @(posedge clk) disable iff (!bp.rst_n)
        ((($past(state.bht_valid) & ~state.bht_valid) == '0) &&
         (bp.bht_valid  === state.bht_valid[bht_ridx]) &&
         (bp.bht_valid2 === state.bht_valid[bht_ridx2]));
    endproperty
    ap_bpu_a_005: assert property (p_bpu_a_005_bht_valid_sticky)
        else begin fail_l1[5]++; total_fail++;
            $error("BPU-A-005: BHT valid cleared without reset / read mismatch"); end
    cp_bpu_a_005: cover property (@(posedge clk) disable iff (!bp.rst_n)
        (bp.bht_valid === 1'b1) || (bp.bht_valid2 === 1'b1));


    // Previous-cycle snapshot of the BHT update port.  Used by the step/saturate
    // property instead of $past() on a variable-indexed interface array, which
    // xsim 2023.2 does not sample reliably.
    logic              prev_bht_upd = 1'b0;
    logic              prev_bht_valid = 1'b0;
    logic              prev_bht_taken = 1'b0;
    logic [BHT_IW-1:0] prev_bht_uidx = '0;
    logic [1:0]        prev_bht_sat = 2'b00;
    always_ff @(posedge clk or negedge bp.rst_n) begin
        if (!bp.rst_n) begin
            prev_bht_upd   <= 1'b0;
            prev_bht_valid <= 1'b0;
            prev_bht_taken <= 1'b0;
            prev_bht_uidx  <= '0;
            prev_bht_sat   <= 2'b00;
        end else begin
            prev_bht_upd   <= bp.bht_upd_vd;
            prev_bht_valid <= (bp.bht_upd_vd) ? state.bht_valid[bht_uidx] : 1'b0;
            prev_bht_taken <= bp.bht_upd_taken;
            prev_bht_uidx  <= bht_uidx;
            prev_bht_sat   <= state.bht_sat[bht_uidx];
        end
    end

    // ================================================================== BPU-A-006
    // BPU-A-006: BHT update saturates at 11/00 (no wrap); normal steps move by one.
    property p_bpu_a_006_saturate_11;
        @(posedge clk) disable iff (!bp.rst_n)
        bht_upd_sat11 |=> (state.bht_sat[$past(bht_uidx)] == 2'b11);
    endproperty
    ap_bpu_a_006_sat11: assert property (p_bpu_a_006_saturate_11)
        else begin fail_l1[6]++; total_fail++;
            $error("BPU-A-006: BHT counter wrapped above 11"); end
    property p_bpu_a_006_saturate_00;
        @(posedge clk) disable iff (!bp.rst_n)
        bht_upd_sat00 |=> (state.bht_sat[$past(bht_uidx)] == 2'b00);
    endproperty
    ap_bpu_a_006_sat00: assert property (p_bpu_a_006_saturate_00)
        else begin fail_l1[6]++; total_fail++;
            $error("BPU-A-006: BHT counter wrapped below 00"); end
    property p_bpu_a_006_step;
        @(posedge clk) disable iff (!bp.rst_n)
        (prev_bht_upd && prev_bht_valid) |->
        (state.bht_sat[prev_bht_uidx] ==
            (prev_bht_taken
             ? ((prev_bht_sat == 2'b11) ? 2'b11 : prev_bht_sat + 2'b01)
             : ((prev_bht_sat == 2'b00) ? 2'b00 : prev_bht_sat - 2'b01)));
    endproperty
    ap_bpu_a_006_step: assert property (p_bpu_a_006_step)
        else begin fail_l1[6]++; total_fail++;
            $error("BPU-A-006: BHT counter did not step/saturate per policy"); end
    cp_bpu_a_006: cover property (@(posedge clk) disable iff (!bp.rst_n)
        bht_upd_sat11 || bht_upd_sat00 || (bp.bht_upd_vd && state.bht_valid[bht_uidx]));

    // ================================================================== BPU-A-007
    // BPU-A-007: BHT valid output equals stored valid for the read index; taken equals
    //            the counter MSB (both ports).
    property p_bpu_a_007_bht_read_match;
        @(posedge clk) disable iff (!bp.rst_n)
        ((bp.bht_valid  === state.bht_valid[bht_ridx]) &&
         (bp.bht_taken  === state.bht_sat[bht_ridx][1]) &&
         (bp.bht_valid2 === state.bht_valid[bht_ridx2]) &&
         (bp.bht_taken2 === state.bht_sat[bht_ridx2][1]));
    endproperty
    ap_bpu_a_007: assert property (p_bpu_a_007_bht_read_match)
        else begin fail_l1[7]++; total_fail++;
            $error("BPU-A-007: BHT read outputs do not match stored entry"); end
    cp_bpu_a_007: cover property (@(posedge clk) disable iff (!bp.rst_n)
        (bp.bht_valid === 1'b1) || (bp.bht_valid2 === 1'b1));

    // ================================================================== BPU-A-008
    // BPU-A-008: first update of an untrained BHT entry writes the weak state
    //            matching the outcome (taken -> 10, not-taken -> 01) and sets valid.
    property p_bpu_a_008_bht_warm_start;
        @(posedge clk) disable iff (!bp.rst_n)
        bht_first_upd |=> (
            state.bht_valid[$past(bht_uidx)] &&
            (state.bht_sat[$past(bht_uidx)] ==
                ($past(bp.bht_upd_taken) ? 2'b10 : 2'b01)));
    endproperty
    ap_bpu_a_008: assert property (p_bpu_a_008_bht_warm_start)
        else begin fail_l1[8]++; total_fail++;
            $error("BPU-A-008: BHT warm start state/valid wrong"); end
    cp_bpu_a_008: cover property (@(posedge clk) disable iff (!bp.rst_n) bht_first_upd);

    // ================================================================== BPU-A-009
    // BPU-A-009: BTB hit implies valid and tag match at the query word index.
    property p_bpu_a_009_btb_hit_rule;
        @(posedge clk) disable iff (!bp.rst_n)
        (bp.btb_hit === btb_rhit_exp);
    endproperty
    ap_bpu_a_009: assert property (p_bpu_a_009_btb_hit_rule)
        else begin fail_l1[9]++; total_fail++;
            $error("BPU-A-009: BTB hit does not equal valid & tag match (query=%08h)",
                   bp.btb_query_pc); end
    cp_bpu_a_009: cover property (@(posedge clk) disable iff (!bp.rst_n)
        bp.btb_hit === 1'b1);

    // ================================================================== BPU-A-010
    // BPU-A-010: on a BTB hit, target/safe/is_cond/rvclo/bht_index equal the stored entry.
    property p_bpu_a_010_btb_fields;
        @(posedge clk) disable iff (!bp.rst_n)
        bp.btb_hit |-> (
            (bp.btb_target    === state.btb_target[btb_ridx]) &&
            (bp.btb_safe      === state.btb_safe[btb_ridx]) &&
            (bp.btb_is_cond   === state.btb_is_cond[btb_ridx]) &&
            (bp.btb_rvclo     === state.btb_rvclo[btb_ridx]) &&
            (bp.btb_bht_index === state.btb_bht_index[btb_ridx]));
    endproperty
    ap_bpu_a_010: assert property (p_bpu_a_010_btb_fields)
        else begin fail_l1[10]++; total_fail++;
            $error("BPU-A-010: BTB output fields do not match stored entry"); end
    cp_bpu_a_010: cover property (@(posedge clk) disable iff (!bp.rst_n) bp.btb_hit);

    // ================================================================== BPU-A-011
    // BPU-A-011: BTB update only via a train event; exactly the addressed entry is
    //            written, with the trained tag/target/safe/is_cond/rvclo/bht_index.
    property p_bpu_a_011_btb_no_spurious;
        @(posedge clk) disable iff (!bp.rst_n)
        !$past(bp.btb_upd_vd) |-> (state.btb_valid == $past(state.btb_valid));
    endproperty
    ap_bpu_a_011_no_spurious: assert property (p_bpu_a_011_btb_no_spurious)
        else begin fail_l1[11]++; total_fail++;
            $error("BPU-A-011: BTB valid changed without a train pulse"); end
    property p_bpu_a_011_btb_one_entry;
        @(posedge clk) disable iff (!bp.rst_n)
        bp.btb_upd_vd |=> (
            (state.btb_valid == ($past(state.btb_valid) | (256'd1 << $past(btb_widx)))) &&
            (state.btb_valid[$past(btb_widx)] === 1'b1) &&
            (state.btb_tag[$past(btb_widx)] === $past(btb_wtag)) &&
            (state.btb_target[$past(btb_widx)] === $past(bp.btb_upd_target)) &&
            (state.btb_safe[$past(btb_widx)] === $past(bp.btb_upd_safe)) &&
            (state.btb_is_cond[$past(btb_widx)] === $past(bp.btb_upd_is_cond)) &&
            (state.btb_rvclo[$past(btb_widx)] === $past(bp.btb_upd_rvclo)) &&
            (state.btb_bht_index[$past(btb_widx)] === $past(btb_wbht)));
    endproperty
    ap_bpu_a_011_one_entry: assert property (p_bpu_a_011_btb_one_entry)
        else begin fail_l1[11]++; total_fail++;
            $error("BPU-A-011: BTB train did not write exactly the addressed entry"); end
    cp_bpu_a_011: cover property (@(posedge clk) disable iff (!bp.rst_n) bp.btb_upd_vd);

    // ================================================================== BPU-A-019
    // BPU-A-019: RAS valid/top consistent; push/pop/flush update depth per policy;
    //            no pop effect when empty.  Policy (plan §2.4 rule 8):
    //            push shifts entries and drops the oldest bottom on overflow;
    //            pop shifts the stack and invalidates/zeroes the bottom;
    //            simultaneous push+pop replaces the top;
    //            flush clears the whole stack with highest priority.
    property p_bpu_a_019_top_consistent;
        @(posedge clk) disable iff (!bp.rst_n)
        ((bp.ras_valid === state.ras_valid[0]) &&
         (bp.ras_data_o === state.ras_ra[0]));
    endproperty
    ap_bpu_a_019_top: assert property (p_bpu_a_019_top_consistent)
        else begin fail_l1[19]++; total_fail++;
            $error("BPU-A-019: RAS top/data output inconsistent with stack"); end
    property p_bpu_a_019_flush;
        @(posedge clk) disable iff (!bp.rst_n)
        bp.ras_flush |=> ((state.ras_valid == '0) && (state.ras_ra == '0));
    endproperty
    ap_bpu_a_019_flush: assert property (p_bpu_a_019_flush)
        else begin fail_l1[19]++; total_fail++;
            $error("BPU-A-019: RAS flush did not clear the stack"); end
    property p_bpu_a_019_push;
        @(posedge clk) disable iff (!bp.rst_n)
        ras_push_only |=> (
            (state.ras_valid[0] === 1'b1) &&
            (state.ras_ra[0] === $past(bp.ras_data_i)) &&
            ras_push_valid_ok(state.ras_valid, $past(state.ras_valid)) &&
            ras_push_ra_ok(state.ras_ra, $past(state.ras_ra)));
    endproperty
    ap_bpu_a_019_push: assert property (p_bpu_a_019_push)
        else begin fail_l1[19]++; total_fail++;
            $error("BPU-A-019: RAS push shift/insert wrong"); end
    property p_bpu_a_019_pop;
        @(posedge clk) disable iff (!bp.rst_n)
        ras_pop_only |=> (
            ras_pop_valid_ok(state.ras_valid, $past(state.ras_valid)) &&
            ras_pop_ra_ok(state.ras_ra, $past(state.ras_ra)));
    endproperty
    ap_bpu_a_019_pop: assert property (p_bpu_a_019_pop)
        else begin fail_l1[19]++; total_fail++;
            $error("BPU-A-019: RAS pop shift/clear wrong"); end
    property p_bpu_a_019_pop_empty;
        @(posedge clk) disable iff (!bp.rst_n)
        (ras_pop_only && ras_empty) |=> ((state.ras_valid == '0) &&
                                         (bp.ras_valid === 1'b0));
    endproperty
    ap_bpu_a_019_pop_empty: assert property (p_bpu_a_019_pop_empty)
        else begin fail_l1[19]++; total_fail++;
            $error("BPU-A-019: RAS pop on empty changed valid state"); end
    property p_bpu_a_019_pushpop;
        @(posedge clk) disable iff (!bp.rst_n)
        ras_pushpop |=> (
            (state.ras_valid[0] === 1'b1) &&
            (state.ras_ra[0] === $past(bp.ras_data_i)) &&
            ras_rest_ok_valid(state.ras_valid, $past(state.ras_valid)) &&
            ras_rest_ok_ra(state.ras_ra, $past(state.ras_ra)));
    endproperty
    ap_bpu_a_019_pushpop: assert property (p_bpu_a_019_pushpop)
        else begin fail_l1[19]++; total_fail++;
            $error("BPU-A-019: RAS simultaneous push+pop did not replace top"); end
    cp_bpu_a_019: cover property (@(posedge clk) disable iff (!bp.rst_n) ras_any_op);

    // ================================================================== BPU-A-031
    // BPU-A-031: IBTB hit implies valid and tag match; target matches the stored entry;
    //            index/tag are halfword-granular (bit 0 of PC excluded).
    property p_bpu_a_031_ibtb_hit_rule;
        @(posedge clk) disable iff (!bp.rst_n)
        (bp.ibtb_hit === ibtb_rhit_exp);
    endproperty
    ap_bpu_a_031_hit: assert property (p_bpu_a_031_ibtb_hit_rule)
        else begin fail_l1[31]++; total_fail++;
            $error("BPU-A-031: IBTB hit does not equal valid & halfword tag match (query=%08h)",
                   bp.ibtb_query_pc); end
    property p_bpu_a_031_ibtb_target;
        @(posedge clk) disable iff (!bp.rst_n)
        bp.ibtb_hit |-> (bp.ibtb_target === state.ibtb_target[ibtb_ridx]);
    endproperty
    ap_bpu_a_031_target: assert property (p_bpu_a_031_ibtb_target)
        else begin fail_l1[31]++; total_fail++;
            $error("BPU-A-031: IBTB target does not match stored entry"); end
    cp_bpu_a_031: cover property (@(posedge clk) disable iff (!bp.rst_n) bp.ibtb_hit);

    // ================================================================== BPU-A-032
    // BPU-A-032: IBTB update only from the training pulse; one entry per pulse, with
    //            the resolved target stored at the halfword-granular index/tag.
    property p_bpu_a_032_no_spurious;
        @(posedge clk) disable iff (!bp.rst_n)
        !$past(bp.ibtb_upd_vd) |-> (state.ibtb_valid == $past(state.ibtb_valid));
    endproperty
    ap_bpu_a_032_no_spurious: assert property (p_bpu_a_032_no_spurious)
        else begin fail_l1[32]++; total_fail++;
            $error("BPU-A-032: IBTB valid changed without a train pulse"); end
    property p_bpu_a_032_one_entry;
        @(posedge clk) disable iff (!bp.rst_n)
        bp.ibtb_upd_vd |=> (
            (state.ibtb_valid == ($past(state.ibtb_valid) | (64'd1 << $past(ibtb_widx)))) &&
            (state.ibtb_valid[$past(ibtb_widx)] === 1'b1) &&
            (state.ibtb_tag[$past(ibtb_widx)] === $past(ibtb_wtag)) &&
            (state.ibtb_target[$past(ibtb_widx)] === $past(bp.ibtb_upd_target)));
    endproperty
    ap_bpu_a_032_one_entry: assert property (p_bpu_a_032_one_entry)
        else begin fail_l1[32]++; total_fail++;
            $error("BPU-A-032: IBTB train did not write exactly the addressed entry"); end
    cp_bpu_a_032: cover property (@(posedge clk) disable iff (!bp.rst_n) bp.ibtb_upd_vd);

    // ------------------------------------------------------------------ hit counters
    // Mirrors the paired cover conditions above and gives numeric evidence in the log.
    always @(posedge clk) begin
        if (!bp.rst_n) begin
            prev_rst_n <= 1'b0;
        end else begin
            if (!prev_rst_n) begin
                cov_l1[1]++;
                cov_l1[2]++;
                cov_l1[3]++;
            end
            // A-004: checked every enabled cycle; count cycles with valid-dependent outputs
            if (bp.btb_hit || bp.ibtb_hit || bp.ras_valid || bp.bht_valid || bp.bht_valid2)
                cov_l1[4]++;
            // A-005 / A-007: trained BHT read observed
            if (bp.bht_valid || bp.bht_valid2) begin cov_l1[5]++; cov_l1[7]++; end
            // A-006: saturation boundary / normal step
            if (bht_upd_sat11 || bht_upd_sat00) cov_l1[6]++;
            if (bht_upd_sat11) cov_a006_sat11++;
            if (bht_upd_sat00) cov_a006_sat00++;
            // A-008: first update of an untrained entry
            if (bht_first_upd) begin
                cov_l1[8]++;
                if (bp.bht_upd_taken) cov_a008_taken++; else cov_a008_nt++;
            end
            // A-009 / A-010: BTB hit; tag-mismatch alias miss detail
            if (bp.btb_hit) begin cov_l1[9]++; cov_l1[10]++; end
            if (!bp.btb_hit && state.btb_valid[btb_ridx] && (state.btb_tag[btb_ridx] != btb_rtag))
                cov_a009_tag_miss++;
            // A-011: BTB train pulse
            if (bp.btb_upd_vd) cov_l1[11]++;
            // A-019: RAS operations
            if (ras_any_op) cov_l1[19]++;
            if (ras_push_only) cov_a019_push++;
            if (ras_pop_only)  cov_a019_pop++;
            if (ras_pushpop)   cov_a019_pushpop++;
            if (ras_pop_only && ras_empty) cov_a019_pop_empty++;
            if (bp.ras_flush)  cov_a019_flush++;
            if (ras_push_only && ras_full) cov_a019_overflow++;
            // A-031 / A-032: IBTB hit/update; halfword and tag-miss details
            if (bp.ibtb_hit) begin
                cov_l1[31]++;
                if (bp.ibtb_query_pc[0]) cov_a031_halfword++;
            end
            if (!bp.ibtb_hit && state.ibtb_valid[ibtb_ridx] && (state.ibtb_tag[ibtb_ridx] != ibtb_rtag))
                cov_a031_tag_miss++;
            if (bp.ibtb_upd_vd) cov_l1[32]++;
            prev_rst_n <= 1'b1;
        end
    end

    // ------------------------------------------------------------------ summary
    final begin
        $display("BPU_SVA_SUMMARY L1 failures=%0d", total_fail);
        for (int i = 1; i <= 36; i++) begin
            if (cov_l1[i] != 0 || fail_l1[i] != 0)
                $display("BPU_SVA_COVER L1 BPU-A-%03d hits=%0d fails=%0d", i, cov_l1[i], fail_l1[i]);
        end
        $display("BPU_SVA_DETAIL L1 A006[sat11=%0d sat00=%0d] A008[taken=%0d not_taken=%0d] A009[tag_miss=%0d] A019[push=%0d pop=%0d pushpop=%0d pop_empty=%0d flush=%0d overflow=%0d] A031[halfword_query=%0d tag_miss=%0d]",
                 cov_a006_sat11, cov_a006_sat00, cov_a008_taken, cov_a008_nt, cov_a009_tag_miss,
                 cov_a019_push, cov_a019_pop, cov_a019_pushpop, cov_a019_pop_empty,
                 cov_a019_flush, cov_a019_overflow, cov_a031_halfword, cov_a031_tag_miss);
    end



endmodule : bp_assertions
