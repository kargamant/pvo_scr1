// tb_bp_top.sv - L1 block-level UVM testbench top: predictor leaf blocks + reference env.
`include "scr1_arch_description.svh"
module tb_bp_top;
    import uvm_pkg::*;
    import bp_ref_pkg::*;
    import bp_pkg::*;

    logic clk = 1'b0;
    always #5 clk = ~clk;

    bp_if bp (clk);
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
        run_test();
    end
endmodule
