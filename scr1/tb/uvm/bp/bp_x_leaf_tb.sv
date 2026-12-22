// bp_x_leaf_tb.sv - standalone L1 4-state X-injection testbench for the leaf predictor
// blocks (BHT, BTB, IBTB, RAS, BTFN), driven by scr1/sim/run_x4.sh on xsim 4-state.
//
// Purpose: C29 / CFG-14 / TP-057 (X-propagation, F-022).  It is NOT part of the default
// UVM L1 regression (bp_smoke / bp_sva_directed) and does not touch bp_tests_pkg.sv or
// tb_bp_top.sv: the same RTL leaves and the same a_assertions module (BPU-A-001..011,
// A-019, A-031, A-032, including A-004 output knownness) are instantiated here, while
// stimulus drives X directly on:
//   * ALL inputs before and during reset (queries/updates included), then releases
//     reset with clean inputs;
//   * invalid/gated update payloads (BHT index+taken, BTB pc/target/safe/is_cond/rvclo,
//     IBTB pc/target, RAS data) whenever the corresponding update/push qualifier is 0;
//   * unused index bits of the lookup ports (BHT rindex[31:IDX_W], BTB query PC[1:0],
//     IBTB query PC[0]);
//   * BTFN instruction/PC while btf_vd=0;
//   * mid-run reset with all inputs X, then clean release.
//
// X monitor: explicit $isunknown checks on every valid-qualified output each cycle
// (the "no X on predictor outputs after reset/valid" rule), gated-benign counters for
// uninitialized BTB/IBTB payload read while hit=0 and for BTFN target while vd=0, and
// checks that X-injected cycles do not change valid table state.  The TB prints:
//   BPU_X_LEAF_SUMMARY checks=N fail=0 ...   (run_x4.sh fails if fail!=0)
// alongside the bp_assertions `BPU_SVA_SUMMARY L1 failures=0` line.
`include "scr1_arch_description.svh"

module tb_bp_x_leaf;
    localparam int BHT_SIZE  = SCR1_BP_BHT_SIZE;
    localparam int BHT_IW    = SCR1_BP_BHT_IDX_W;
    localparam int BTB_SIZE  = SCR1_BP_BTB_SIZE;
    localparam int BTB_IW    = SCR1_BP_BTB_IDX_W;
    localparam int IBTB_SIZE = SCR1_BP_IBTB_SIZE;
    localparam int IBTB_IW   = SCR1_BP_IBTB_IDX_W;

    logic clk = 1'b0;
    always #5 clk = ~clk;

    bp_if        bp (clk);
    bp_state_if  state ();

    // Same SVA set as the default L1 environment (observation only).
    bp_assertions u_bp_assertions (
        .clk   (clk),
        .bp    (bp),
        .state (state)
    );

    // Flatten the configured predictor tables (same mapping as tb_bp_top.sv).
    for (genvar gi = 0; gi < 4096; gi++) begin : g_bht_state
        if (gi < SCR1_BP_BHT_SIZE) begin : g_on
            assign state.bht_valid[gi] = i_bht.valid_q[gi];
            assign state.bht_sat[gi]   = i_bht.sat_q[gi];
        end else begin : g_off
            assign state.bht_valid[gi] = 1'b0;
            assign state.bht_sat[gi]   = 2'b00;
        end
    end
    for (genvar gi = 0; gi < 256; gi++) begin : g_btb_state
        if (gi < SCR1_BP_BTB_SIZE) begin : g_on
            assign state.btb_valid[gi]     = i_btb.valid_q[gi];
            assign state.btb_tag[gi]       = i_btb.tag_q[gi];
            assign state.btb_target[gi]    = i_btb.target_q[gi];
            assign state.btb_safe[gi]      = i_btb.safe_q[gi];
            assign state.btb_is_cond[gi]   = i_btb.is_cond_q[gi];
            assign state.btb_rvclo[gi]     = i_btb.rvclo_q[gi];
            assign state.btb_bht_index[gi] = i_btb.bht_index_q[gi];
        end else begin : g_off
            assign state.btb_valid[gi] = 1'b0;   assign state.btb_tag[gi] = '0;
            assign state.btb_target[gi] = '0;    assign state.btb_safe[gi] = 1'b0;
            assign state.btb_is_cond[gi] = 1'b0; assign state.btb_rvclo[gi] = 1'b0;
            assign state.btb_bht_index[gi] = '0;
        end
    end
    for (genvar gi = 0; gi < 64; gi++) begin : g_ibtb_state
        if (gi < SCR1_BP_IBTB_SIZE) begin : g_on
            assign state.ibtb_valid[gi]  = i_ibtb.valid_q[gi];
            assign state.ibtb_tag[gi]    = i_ibtb.tag_q[gi];
            assign state.ibtb_target[gi] = i_ibtb.target_q[gi];
        end else begin : g_off
            assign state.ibtb_valid[gi] = 1'b0; assign state.ibtb_tag[gi] = '0;
            assign state.ibtb_target[gi] = '0;
        end
    end
    for (genvar gi = 0; gi < 8; gi++) begin : g_ras_state
        if (gi < SCR1_RAS_DEPTH) begin : g_on
            assign state.ras_valid[gi] = i_ras.stack_q[gi].valid;
            assign state.ras_ra[gi]    = i_ras.stack_q[gi].ra;
        end else begin : g_off
            assign state.ras_valid[gi] = 1'b0; assign state.ras_ra[gi] = '0;
        end
    end

    logic [SCR1_BP_BHT_IDX_W-1:0] btb_bht_index_w;
    assign bp.btb_bht_index = {{(32-SCR1_BP_BHT_IDX_W){1'b0}}, btb_bht_index_w};

    scr1_pipe_bht #(
        .SCR1_BHT_SIZE  (SCR1_BP_BHT_SIZE),
        .SCR1_BHT_IDX_W (SCR1_BP_BHT_IDX_W)
    ) i_bht (
        .clk             (clk),
        .rst_n           (bp.rst_n),
        .bht_rindex_i    (bp.bht_rindex[BHT_IW-1:0]),
        .bht_valid_o     (bp.bht_valid),
        .bht_taken_o     (bp.bht_taken),
        .bht_rindex2_i   (bp.bht_rindex2[BHT_IW-1:0]),
        .bht_valid2_o    (bp.bht_valid2),
        .bht_taken2_o    (bp.bht_taken2),
        .bht_upd_vd_i    (bp.bht_upd_vd),
        .bht_upd_index_i (bp.bht_upd_index[BHT_IW-1:0]),
        .bht_upd_taken_i (bp.bht_upd_taken)
    );

    scr1_pipe_btb #(
        .SCR1_BTB_SIZE  (SCR1_BP_BTB_SIZE),
        .SCR1_BTB_IDX_W (SCR1_BP_BTB_IDX_W)
    ) i_btb (
        .clk               (clk),
        .rst_n             (bp.rst_n),
        .btb_flush_i       (1'b0),   // D-02/OI-13: leaf-state UVM/X bench has no FENCE.I flush
        .btb_query_pc_i    (bp.btb_query_pc),
        .btb_hit_o         (bp.btb_hit),
        .btb_target_o      (bp.btb_target),
        .btb_safe_o        (bp.btb_safe),
        .btb_is_cond_o     (bp.btb_is_cond),
        .btb_rvclo_o       (bp.btb_rvclo),
        .btb_bht_index_o   (btb_bht_index_w),
        .btb_upd_vd_i      (bp.btb_upd_vd),
        .btb_upd_pc_i      (bp.btb_upd_pc),
        .btb_upd_target_i  (bp.btb_upd_target),
        .btb_upd_safe_i    (bp.btb_upd_safe),
        .btb_upd_is_cond_i (bp.btb_upd_is_cond),
        .btb_upd_rvclo_i   (bp.btb_upd_rvclo)
    );

    scr1_pipe_ibtb #(
        .SCR1_IBTB_SIZE  (SCR1_BP_IBTB_SIZE),
        .SCR1_IBTB_IDX_W (SCR1_BP_IBTB_IDX_W)
    ) i_ibtb (
        .clk                (clk),
        .rst_n              (bp.rst_n),
        .ibtb_query_pc_i    (bp.ibtb_query_pc),
        .ibtb_hit_o         (bp.ibtb_hit),
        .ibtb_target_o      (bp.ibtb_target),
        .ibtb_upd_vd_i      (bp.ibtb_upd_vd),
        .ibtb_upd_pc_i      (bp.ibtb_upd_pc),
        .ibtb_upd_target_i  (bp.ibtb_upd_target)
    );

    scr1_pipe_ras #(
        .SCR1_RAS_DEPTH (SCR1_RAS_DEPTH)
    ) i_ras (
        .clk         (clk),
        .rst_n       (bp.rst_n),
        .ras_flush_i (bp.ras_flush),
        .ras_push_i  (bp.ras_push),
        .ras_pop_i   (bp.ras_pop),
        .ras_data_i  (bp.ras_data_i),
        .ras_valid_o (bp.ras_valid),
        .ras_data_o  (bp.ras_data_o)
    );

    scr1_pipe_bpred #(
        .SCR1_BP_PREDICT_BRANCHES (1'b1),
        .SCR1_BP_PREDICT_RVC      (1'b1)
    ) i_bpred (
        .clk                (clk),
        .rst_n              (bp.rst_n),
        .bp_instr_i         (bp.btf_instr),
        .bp_pc_i            (bp.btf_pc),
        .bp_vd_i            (bp.btf_vd),
        .bp_predict_taken_o (bp.btf_predict_taken),
        .bp_predict_pc_o    (bp.btf_predict_pc),
        .bp_is_branch_o     (bp.btf_is_branch),
        .bp_bht_valid_i     (bp.btf_bht_valid),
        .bp_bht_taken_i     (bp.btf_bht_taken)
    );

    // ---------------------------------------------------------------- encoding helpers
    function automatic bit [31:0] enc_b(int imm, bit [2:0] f3 = 3'b000);
        bit [12:0] i;
        i = imm[12:0];
        return {i[12], i[10:5], 5'd0, 5'd0, f3, i[4:1], i[11], 7'b1100011};
    endfunction

    // ---------------------------------------------------------------- X monitor
    int unsigned x_checks = 0;
    int unsigned x_fails  = 0;
    int unsigned x_cycles = 0;
    // evidence counters (must be non-zero: proves 4-state X was really driven/observed)
    int unsigned gated_btb_x = 0;   // uninitialised BTB payload X read while hit=0
    int unsigned gated_ibtb_x = 0;  // uninitialised IBTB payload X read while hit=0
    int unsigned gated_btf_x = 0;   // BTFN target X while btf_vd=0
    int unsigned inj_cycles = 0;    // cycles with gated X injected on update/RAS payloads

    function automatic void xchk(input bit ok, input string msg);
        x_checks++;
        if (!ok) begin
            x_fails++;
            if (x_fails <= 25) $display("BPU_X_LEAF_ERROR: %s (t=%0t)", msg, $time);
        end
    endfunction

    // "No X on predictor outputs after reset/valid": unconditional flags always known;
    // payloads only checked when their valid/hit/vd qualifier is 1 (A-004 semantics).
    task automatic check_out_known(input string tag);
        x_cycles++;
        xchk(!$isunknown({bp.bht_valid, bp.bht_taken, bp.bht_valid2, bp.bht_taken2}),
             $sformatf("%s: BHT outputs unknown", tag));
        xchk(!$isunknown(bp.btb_hit), $sformatf("%s: btb_hit unknown", tag));
        if (bp.btb_hit === 1'b1)
            xchk(!$isunknown({bp.btb_target, bp.btb_safe, bp.btb_is_cond, bp.btb_rvclo,
                              bp.btb_bht_index}),
                 $sformatf("%s: BTB hit payload unknown", tag));
        xchk(!$isunknown(bp.ibtb_hit), $sformatf("%s: ibtb_hit unknown", tag));
        if (bp.ibtb_hit === 1'b1)
            xchk(!$isunknown(bp.ibtb_target), $sformatf("%s: IBTB hit target unknown", tag));
        xchk(!$isunknown(bp.ras_valid), $sformatf("%s: ras_valid unknown", tag));
        if (bp.ras_valid === 1'b1)
            xchk(!$isunknown(bp.ras_data_o), $sformatf("%s: RAS top unknown", tag));
        xchk(!$isunknown({bp.btf_predict_taken, bp.btf_is_branch}),
             $sformatf("%s: BTFN flags unknown", tag));
        if (bp.btf_vd === 1'b1)
            xchk(!$isunknown(bp.btf_predict_pc), $sformatf("%s: BTFN target unknown while vd=1", tag));
    endtask

    // Drive all inputs to X (used pre-reset and for the mid-run X reset).
    task automatic drive_all_x();
        bp.bht_rindex      = 'x; bp.bht_rindex2   = 'x;
        bp.bht_upd_vd      = 1'bx; bp.bht_upd_index = 'x; bp.bht_upd_taken = 1'bx;
        bp.btb_query_pc    = 'x;
        bp.btb_upd_vd      = 1'bx; bp.btb_upd_pc = 'x; bp.btb_upd_target = 'x;
        bp.btb_upd_safe    = 1'bx; bp.btb_upd_is_cond = 1'bx; bp.btb_upd_rvclo = 1'bx;
        bp.ibtb_query_pc   = 'x;
        bp.ibtb_upd_vd     = 1'bx; bp.ibtb_upd_pc = 'x; bp.ibtb_upd_target = 'x;
        bp.ras_flush       = 1'bx; bp.ras_push = 1'bx; bp.ras_pop = 1'bx; bp.ras_data_i = 'x;
        bp.btf_instr       = 'x; bp.btf_pc = 'x; bp.btf_vd = 1'bx;
        bp.btf_bht_valid   = 1'bx; bp.btf_bht_taken = 1'bx;
    endtask

    // Clean idle inputs (all zero / invalid).
    task automatic drive_idle();
        bp.bht_rindex      = '0; bp.bht_rindex2   = '0;
        bp.bht_upd_vd      = 1'b0; bp.bht_upd_index = '0; bp.bht_upd_taken = 1'b0;
        bp.btb_query_pc    = '0;
        bp.btb_upd_vd      = 1'b0; bp.btb_upd_pc = '0; bp.btb_upd_target = '0;
        bp.btb_upd_safe    = 1'b0; bp.btb_upd_is_cond = 1'b0; bp.btb_upd_rvclo = 1'b0;
        bp.ibtb_query_pc   = '0;
        bp.ibtb_upd_vd     = 1'b0; bp.ibtb_upd_pc = '0; bp.ibtb_upd_target = '0;
        bp.ras_flush       = 1'b0; bp.ras_push = 1'b0; bp.ras_pop = 1'b0; bp.ras_data_i = '0;
        bp.btf_instr       = '0; bp.btf_pc = '0; bp.btf_vd = 1'b0;
        bp.btf_bht_valid   = 1'b0; bp.btf_bht_taken = 1'b0;
    endtask

    // Drive X on update/RAS payloads while their qualifiers are 0 (keeps lookup ports
    // clean so read outputs stay valid); the caller sets the clean read controls first.
    task automatic drive_gated_x_payloads();
        bp.bht_upd_vd    = 1'b0; bp.bht_upd_index = 'x; bp.bht_upd_taken = 1'bx;
        bp.btb_upd_vd    = 1'b0; bp.btb_upd_pc = 'x; bp.btb_upd_target = 'x;
        bp.btb_upd_safe  = 1'bx; bp.btb_upd_is_cond = 1'bx; bp.btb_upd_rvclo = 1'bx;
        bp.ibtb_upd_vd   = 1'b0; bp.ibtb_upd_pc = 'x; bp.ibtb_upd_target = 'x;
        bp.ras_flush     = 1'b0; bp.ras_push = 1'b0; bp.ras_pop = 1'b0; bp.ras_data_i = 'x;
        bp.btf_vd        = 1'b0; bp.btf_instr = 'x; bp.btf_pc = 'x;
        bp.btf_bht_valid = 1'bx; bp.btf_bht_taken = 1'bx;
        inj_cycles++;
    endtask

    // Snapshots for the "invalid-X update changed no valid state" check.
    logic [4095:0]      snap_bht_valid;
    logic [255:0]       snap_btb_valid;
    logic [63:0]        snap_ibtb_valid;
    logic [7:0]         snap_ras_valid;
    logic [4095:0][1:0] snap_bht_sat;

    // ---------------------------------------------------------------- main sequence
    initial begin
        // ---- S1: pre-reset / reset with ALL inputs X (queries and updates included).
        bp.rst_n = 1'b0;
        drive_all_x();
        repeat (3) @(negedge clk);

        // ---- S2: clean reset release; outputs must be known (A-001..004).
        drive_idle();
        bp.rst_n = 1'b1;
        @(negedge clk);
        check_out_known("post-reset");
        xchk(bp.bht_valid === 1'b0 && bp.bht_valid2 === 1'b0, "post-reset: BHT valid not 0");
        xchk(bp.btb_hit === 1'b0, "post-reset: BTB hit not 0");
        xchk(bp.ibtb_hit === 1'b0, "post-reset: IBTB hit not 0");
        xchk(bp.ras_valid === 1'b0 && bp.ras_data_o === '0, "post-reset: RAS not empty/zero");
        xchk(state.bht_valid === '0 && state.btb_valid === '0 &&
             state.ibtb_valid === '0 && state.ras_valid === '0,
             "post-reset: table valid state not cleared");

        // ---- S3: gated X on invalid update/RAS payloads and BTFN with vd=0.
        snap_bht_valid  = state.bht_valid;
        snap_bht_sat    = state.bht_sat;
        snap_btb_valid  = state.btb_valid;
        snap_ibtb_valid = state.ibtb_valid;
        snap_ras_valid  = state.ras_valid;
        drive_idle();
        drive_gated_x_payloads();
        bp.bht_rindex = '0; bp.bht_rindex2 = '0;
        bp.btb_query_pc = '0; bp.ibtb_query_pc = '0;
        repeat (3) begin
            @(negedge clk);
            check_out_known("gated-X invalid payloads");
            xchk(bp.btf_predict_taken === 1'b0 && bp.btf_is_branch === 1'b0,
                 "BTFN flags not 0 while vd=0 with X instr/pc");
            if ($isunknown(bp.btf_predict_pc)) gated_btf_x++;
        end
        // invalid-X updates must not have trained anything
        xchk(state.bht_valid === snap_bht_valid, "invalid-X BHT update changed valid state");
        xchk(state.btb_valid === snap_btb_valid, "invalid-X BTB update changed valid state");
        xchk(state.ibtb_valid === snap_ibtb_valid, "invalid-X IBTB update changed valid state");
        xchk(state.btb_valid === '0 && state.ibtb_valid === '0,
             "invalid-X BTB/IBTB update set a valid bit");
        xchk(state.ras_valid === snap_ras_valid && state.ras_valid === '0,
             "invalid-X RAS data changed stack state");
        // note: BHT first update is never valid here; sat_q reset to 0 so no X leaks.

        // ---- S4: uninitialized table payload is X in 4-state, but gated by hit=0.
        drive_idle();
        bp.btb_query_pc  = 32'h0000_0100;   // never trained
        bp.ibtb_query_pc = 32'h0000_0100;   // never trained
        bp.bht_rindex    = 32'h0000_0020;
        repeat (2) begin
            @(negedge clk);
            check_out_known("uninitialised table lookup");
            xchk(bp.btb_hit === 1'b0 && bp.ibtb_hit === 1'b0 && bp.bht_valid === 1'b0,
                 "uninitialised lookup unexpectedly hits");
            if ($isunknown({bp.btb_target, bp.btb_safe, bp.btb_is_cond, bp.btb_rvclo,
                            bp.btb_bht_index})) gated_btb_x++;
            if ($isunknown(bp.ibtb_target)) gated_ibtb_x++;
        end

        // ---- S5: valid BHT train/read with X on all OTHER gated payloads.
        // first update: taken -> valid=1, counter=10 (A-008)
        drive_gated_x_payloads();
        bp.btf_vd = 1'b0;
        bp.bht_upd_vd = 1'b1; bp.bht_upd_index = 32'h10; bp.bht_upd_taken = 1'b1;
        bp.bht_rindex = 32'h10; bp.bht_rindex2 = 32'h10;
        @(negedge clk);
        check_out_known("BHT first update (other payloads X)");
        // read back: valid=1, taken=1; step 10 -> 01 with taken=0
        drive_gated_x_payloads();
        bp.bht_rindex = 32'h10; bp.bht_rindex2 = 32'h10;
        @(negedge clk);
        xchk(bp.bht_valid === 1'b1 && bp.bht_taken === 1'b1, "BHT read after taken train wrong");
        xchk(bp.bht_valid2 === 1'b1 && bp.bht_taken2 === 1'b1, "BHT port2 read after train wrong");
        bp.bht_upd_vd = 1'b1; bp.bht_upd_index = 32'h10; bp.bht_upd_taken = 1'b0;
        @(negedge clk);
        xchk(bp.bht_valid === 1'b1 && bp.bht_taken === 1'b0, "BHT step 10->01 wrong");

        // ---- S6: valid BTB/IBTB/RAS/BTFN operation with X on unrelated gated fields.
        // BTB train 0x400 -> 0x408, safe=1, cond=1, rvclo=0 (bht/ibtb/ras payloads X)
        drive_gated_x_payloads();
        bp.btb_upd_vd = 1'b1; bp.btb_upd_pc = 32'h0000_0400;
        bp.btb_upd_target = 32'h0000_0408; bp.btb_upd_safe = 1'b1;
        bp.btb_upd_is_cond = 1'b1; bp.btb_upd_rvclo = 1'b0;
        bp.btb_query_pc = 32'h0000_0400;
        @(negedge clk);
        xchk(bp.btb_hit === 1'b1, "BTB hit after train wrong");
        xchk(bp.btb_target === 32'h0000_0408 && bp.btb_safe === 1'b1 &&
             bp.btb_is_cond === 1'b1 && bp.btb_rvclo === 1'b0 &&
             bp.btb_bht_index === (32'h0000_0400 >> 1), "BTB trained fields wrong");
        // read with low 2 query bits X (unused: index/tag are PC[9:2]/PC[31:10])
        drive_gated_x_payloads();
        bp.btb_query_pc = 32'h0000_0400;
        bp.btb_query_pc[1:0] = 2'bxx;
        @(negedge clk);
        check_out_known("BTB read with X low bits");
        xchk(bp.btb_hit === 1'b1 && bp.btb_target === 32'h0000_0408,
             "BTB hit/target changed by X on unused query bits");
        // tag-miss query 0x800 -> hit 0, output still known
        drive_idle();
        bp.btb_query_pc = 32'h0000_0800;
        @(negedge clk);
        check_out_known("BTB tag-miss");
        xchk(bp.btb_hit === 1'b0, "BTB tag-miss hit != 0");

        // IBTB train 0x300 -> 0x340; query with bit0 X; tag-miss 0x380
        drive_gated_x_payloads();
        bp.ibtb_upd_vd = 1'b1; bp.ibtb_upd_pc = 32'h0000_0300;
        bp.ibtb_upd_target = 32'h0000_0340;
        bp.ibtb_query_pc = 32'h0000_0300;
        @(negedge clk);
        xchk(bp.ibtb_hit === 1'b1 && bp.ibtb_target === 32'h0000_0340,
             "IBTB trained entry wrong");
        drive_gated_x_payloads();
        bp.ibtb_query_pc = 32'h0000_0300;
        bp.ibtb_query_pc[0] = 1'bx;
        @(negedge clk);
        check_out_known("IBTB read with X bit0");
        xchk(bp.ibtb_hit === 1'b1 && bp.ibtb_target === 32'h0000_0340,
             "IBTB hit/target changed by X on unused query bit0");
        drive_idle();
        bp.ibtb_query_pc = 32'h0000_0380;
        @(negedge clk);
        xchk(bp.ibtb_hit === 1'b0, "IBTB tag-miss hit != 0");

        // RAS: push 0x2000 / push 0x2004 / pop / pop with X on other gated payloads and
        // X on ras_data_i whenever push=0 (including pop cycles); push+pop replace.
        drive_gated_x_payloads();
        bp.ras_push = 1'b1; bp.ras_data_i = 32'h0000_2000;
        @(negedge clk);
        xchk(bp.ras_valid === 1'b1 && bp.ras_data_o === 32'h0000_2000, "RAS push #1 wrong");
        drive_gated_x_payloads();
        bp.ras_push = 1'b1; bp.ras_data_i = 32'h0000_2004;
        @(negedge clk);
        xchk(bp.ras_valid === 1'b1 && bp.ras_data_o === 32'h0000_2004, "RAS push #2 wrong");
        drive_gated_x_payloads();   // pop with ras_data_i X, push=0
        bp.ras_pop = 1'b1;
        @(negedge clk);
        xchk(bp.ras_valid === 1'b1 && bp.ras_data_o === 32'h0000_2000, "RAS pop #1 wrong");
        drive_gated_x_payloads();
        bp.ras_pop = 1'b1;
        @(negedge clk);
        xchk(bp.ras_valid === 1'b0, "RAS pop #2 did not empty stack");
        // push+pop replace top with X on all other gated payloads
        drive_gated_x_payloads();
        bp.ras_push = 1'b1; bp.ras_data_i = 32'h0000_2010;
        bp.ras_pop = 1'b1;
        @(negedge clk);
        xchk(bp.ras_valid === 1'b1 && bp.ras_data_o === 32'h0000_2010,
             "RAS push+pop replace wrong");
        drive_gated_x_payloads();
        bp.ras_pop = 1'b1;
        @(negedge clk);
        xchk(bp.ras_valid === 1'b0, "RAS pop after push+pop did not empty");

        // BTFN valid predictions (backward taken branch, not-taken branch, nop) while
        // all update/RAS payloads are X.
        drive_gated_x_payloads();
        bp.btf_vd = 1'b1; bp.btf_instr = enc_b(-8); bp.btf_pc = 32'h0000_0400;
        bp.btf_bht_valid = 1'b1; bp.btf_bht_taken = 1'b1;
        @(negedge clk);
        check_out_known("BTFN valid backward taken");
        xchk(bp.btf_predict_taken === 1'b1 && bp.btf_is_branch === 1'b1 &&
             bp.btf_predict_pc === 32'h0000_03F8, "BTFN backward-taken prediction wrong");
        drive_gated_x_payloads();
        bp.btf_vd = 1'b1; bp.btf_instr = 32'h0000_0013;   // nop
        bp.btf_pc = 32'h0000_0400; bp.btf_bht_valid = 1'b0;
        @(negedge clk);
        check_out_known("BTFN valid nop");
        xchk(bp.btf_predict_taken === 1'b0 && bp.btf_is_branch === 1'b0,
             "BTFN nop prediction wrong");

        // ---- S7: intermediate clean idle (assertions settle), then mid-run reset with
        // ALL inputs X (including queries); release clean and verify reset state.
        drive_idle();
        repeat (2) @(negedge clk);
        check_out_known("pre second reset");
        // trained entries are present (BHT 0x10, BTB 0x400, RAS empty)
        bp.btb_query_pc = 32'h0000_0400;
        bp.bht_rindex = 32'h10; bp.bht_rindex2 = 32'h10;
        bp.btf_vd = 1'b1; bp.btf_instr = enc_b(-8); bp.btf_pc = 32'h0000_0400;
        bp.btf_bht_valid = 1'b1; bp.btf_bht_taken = 1'b1;
        @(negedge clk);
        xchk(bp.btb_hit === 1'b1 && bp.bht_valid === 1'b1,
             "pre-reset trained state missing");
        // mid-run reset, all inputs X
        bp.rst_n = 1'b0;
        drive_all_x();
        repeat (2) @(negedge clk);
        // release clean
        drive_idle();
        bp.rst_n = 1'b1;
        @(negedge clk);
        check_out_known("post-mid-reset");
        xchk(bp.bht_valid === 1'b0 && bp.bht_valid2 === 1'b0, "post-mid-reset: BHT not clear");
        xchk(bp.btb_hit === 1'b0, "post-mid-reset: BTB not clear");
        xchk(bp.ibtb_hit === 1'b0, "post-mid-reset: IBTB not clear");
        xchk(bp.ras_valid === 1'b0 && bp.ras_data_o === '0, "post-mid-reset: RAS not clear");
        xchk(state.bht_valid === '0 && state.btb_valid === '0 &&
             state.ibtb_valid === '0 && state.ras_valid === '0,
             "post-mid-reset: table valid state not cleared");

        // ---- S8: retrain after mid-run reset (clean state, no stale entries).
        drive_gated_x_payloads();
        bp.bht_upd_vd = 1'b1; bp.bht_upd_index = 32'h10; bp.bht_upd_taken = 1'b0;
        bp.bht_rindex = 32'h10; bp.bht_rindex2 = 32'h10;
        bp.btb_query_pc = 32'h0000_0400;
        @(negedge clk);
        drive_gated_x_payloads();
        bp.bht_rindex = 32'h10; bp.bht_rindex2 = 32'h10;
        bp.btb_query_pc = 32'h0000_0400;
        @(negedge clk);
        check_out_known("post-mid-reset retrain");
        xchk(bp.bht_valid === 1'b1 && bp.bht_taken === 1'b0, "retrain BHT wrong");
        xchk(bp.btb_hit === 1'b0, "stale BTB entry survived reset");
        xchk(bp.ibtb_hit === 1'b0, "stale IBTB entry survived reset");

        // ---- summary / gates
        drive_idle();
        @(negedge clk);
        check_out_known("final idle");
        xchk(gated_btb_x > 0, "no gated BTB payload X observed (4-state probe inactive?)");
        xchk(gated_ibtb_x > 0, "no gated IBTB payload X observed (4-state probe inactive?)");
        xchk(gated_btf_x > 0, "no gated BTFN target X observed while vd=0");
        xchk(inj_cycles > 0, "no X-injection cycles executed");
        $display("BPU_X_LEAF_SUMMARY checks=%0d fail=%0d cycles=%0d inj_cycles=%0d gated_btb_x=%0d gated_ibtb_x=%0d gated_btf_x=%0d",
                 x_checks, x_fails, x_cycles, inj_cycles, gated_btb_x, gated_ibtb_x, gated_btf_x);
        $finish;
    end
endmodule
