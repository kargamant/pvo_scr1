// tb_bp_top.sv - L1 block-level UVM testbench top: predictor leaf blocks + reference env.
`include "scr1_arch_description.svh"
module tb_bp_top;
    import uvm_pkg::*;
    import bp_ref_pkg::*;
    import bp_pkg::*;
    import bp_sva_pkg::*;
    import bp_tests_pkg::*;
    import bp_trace_pkg::*;

    logic clk = 1'b0;
    always #5 clk = ~clk;

    bp_if bp (clk);
    bp_state_if state();

    // BPU-A-xxx SVA set for the leaf blocks (observation only; see bp_assertions.sv).
    bp_assertions u_bp_assertions (
        .clk   (clk),
        .bp    (bp),
        .state (state)
    );

    // Flatten the configured predictor tables for the end-of-test table compare.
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
        .bht_rindex_i    (bp.bht_rindex[SCR1_BP_BHT_IDX_W-1:0]),
        .bht_valid_o     (bp.bht_valid),
        .bht_taken_o     (bp.bht_taken),
        .bht_rindex2_i   (bp.bht_rindex2[SCR1_BP_BHT_IDX_W-1:0]),
        .bht_valid2_o    (bp.bht_valid2),
        .bht_taken2_o    (bp.bht_taken2),
        .bht_upd_vd_i    (bp.bht_upd_vd),
        .bht_upd_index_i (bp.bht_upd_index[SCR1_BP_BHT_IDX_W-1:0]),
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
        .clk             (clk),
        .rst_n           (bp.rst_n),
        .ibtb_query_pc_i (bp.ibtb_query_pc),
        .ibtb_hit_o      (bp.ibtb_hit),
        .ibtb_target_o   (bp.ibtb_target),
        .ibtb_upd_vd_i   (bp.ibtb_upd_vd),
        .ibtb_upd_pc_i   (bp.ibtb_upd_pc),
        .ibtb_upd_target_i (bp.ibtb_upd_target)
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

    initial begin
        bp_cfg cfg = new();
        cfg.bht_size  = SCR1_BP_BHT_SIZE;   cfg.bht_w  = SCR1_BP_BHT_IDX_W;
        cfg.btb_size  = SCR1_BP_BTB_SIZE;   cfg.btb_w  = SCR1_BP_BTB_IDX_W;
        cfg.ibtb_size = SCR1_BP_IBTB_SIZE;  cfg.ibtb_w = SCR1_BP_IBTB_IDX_W;
        cfg.ras_depth = SCR1_RAS_DEPTH;
        uvm_config_db #(bp_cfg)::set(null, "*", "bp_cfg", cfg);
        uvm_config_db #(virtual bp_if)::set(null, "*", "bp_vif", bp);
        uvm_config_db #(virtual bp_state_if)::set(null, "*", "bp_state_vif", state);
        run_test();
    end
endmodule
