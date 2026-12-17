// pred_if.sv - core-level predictor observation interface (general predictor harness).
// Observation only: every signal is wired in tb_top from existing IFU/EXU/pipeline signals;
// nothing here drives the DUT.
`include "scr1_arch_description.svh"
interface pred_if (input logic clk);
    logic        rst_n;

    // head / IDU context
    logic [31:0] head_pc;
    logic [31:0] head_instr;
    logic        head_rvc;
    logic        head_vd;
    logic        head_rdy;
    logic        head_err;
    logic        head_consumed;

    // BTFN + BHT head read + BTB/BHT fetch-side
    logic        btf_taken;
    logic [31:0] btf_pc;
    logic        btf_is_branch;
    logic        bht_valid, bht_taken;
    logic        bht_valid2, bht_taken2;
    logic [31:0] fetch_pc;         // fetch word address (PC with low bits 0)
    logic        btb_hit, btb_safe, btb_is_cond, btb_rvclo;
    logic [31:0] btb_target;
    logic [31:0] btb_bht_index;
    logic        btb_steer_req;
    logic        entered_high;

    // IBTB / RAS
    logic        ibtb_hit;
    logic [31:0] ibtb_target;
    logic        ras_valid;
    logic [31:0] ras_top;
    logic        ras_push, ras_pop;
    logic [31:0] ras_link;

    // combined prediction and redirect events
    logic        bp_any_taken;
    logic [31:0] bp_any_target;
    logic        bp_redirect_req;
    logic        bp_steer_commit;
    logic        bp_steer_misfetch;
    logic        handshake;        // imem handshake done this cycle
    logic        fsm_fetch;        // IFU fetch FSM in FETCH
    logic        pc_new_req_i2;    // effective redirect (EXU or predictor)
    logic        straddle_pend;    // pending straddle steer redirect

    // training channels (inputs to IFU, driven by EXU)
    logic        bht_upd_vd, bht_upd_taken;
    logic [31:0] bht_upd_index;
    logic        btb_upd_vd, btb_upd_safe, btb_upd_is_cond, btb_upd_rvclo;
    logic [31:0] btb_upd_pc, btb_upd_target;
    logic        ibtb_upd_vd;
    logic [31:0] ibtb_upd_pc, ibtb_upd_target;
    logic        exu_redirect;
    logic [31:0] exu_redirect_pc;

    // EXU resolution for mispredict coverage
    logic [31:0] exu_pc;
    logic        jb_taken;
    logic [31:0] jb_new_pc;
    logic        mispredict, mis_dir, mis_ind, mis_ret;
endinterface
