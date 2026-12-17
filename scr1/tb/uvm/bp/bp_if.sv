// bp_if.sv - block-level predictor interface (L1).
// Drives the leaf predictor blocks (BHT, BTB, IBTB, RAS, BTFN) directly.
`include "scr1_arch_description.svh"
interface bp_if (input logic clk);
    logic                                   rst_n;

    // BHT (two read ports + update port)
    logic [SCR1_BP_BHT_IDX_W-1:0]           bht_rindex;
    logic                                   bht_valid;
    logic                                   bht_taken;
    logic [SCR1_BP_BHT_IDX_W-1:0]           bht_rindex2;
    logic                                   bht_valid2;
    logic                                   bht_taken2;
    logic                                   bht_upd_vd;
    logic [SCR1_BP_BHT_IDX_W-1:0]           bht_upd_index;
    logic                                   bht_upd_taken;

    // BTB (query + train)
    logic [`SCR1_XLEN-1:0]                  btb_query_pc;
    logic                                   btb_hit;
    logic [`SCR1_XLEN-1:0]                  btb_target;
    logic                                   btb_safe;
    logic                                   btb_is_cond;
    logic                                   btb_rvclo;
    logic [SCR1_BP_BHT_IDX_W-1:0]           btb_bht_index;
    logic                                   btb_upd_vd;
    logic [`SCR1_XLEN-1:0]                  btb_upd_pc;
    logic [`SCR1_XLEN-1:0]                  btb_upd_target;
    logic                                   btb_upd_safe;
    logic                                   btb_upd_is_cond;
    logic                                   btb_upd_rvclo;

    // IBTB (query + train)
    logic [`SCR1_XLEN-1:0]                  ibtb_query_pc;
    logic                                   ibtb_hit;
    logic [`SCR1_XLEN-1:0]                  ibtb_target;
    logic                                   ibtb_upd_vd;
    logic [`SCR1_XLEN-1:0]                  ibtb_upd_pc;
    logic [`SCR1_XLEN-1:0]                  ibtb_upd_target;

    // RAS
    logic                                   ras_flush;
    logic                                   ras_push;
    logic                                   ras_pop;
    logic [`SCR1_XLEN-1:0]                  ras_data_i;
    logic                                   ras_valid;
    logic [`SCR1_XLEN-1:0]                  ras_data_o;

    // BTFN (combinational; BHT head read feeds the direction)
    logic [`SCR1_XLEN-1:0]                  btf_instr;
    logic [`SCR1_XLEN-1:0]                  btf_pc;
    logic                                   btf_vd;
    logic                                   btf_bht_valid;
    logic                                   btf_bht_taken;
    logic                                   btf_predict_taken;
    logic [`SCR1_XLEN-1:0]                  btf_predict_pc;
    logic                                   btf_is_branch;
endinterface
