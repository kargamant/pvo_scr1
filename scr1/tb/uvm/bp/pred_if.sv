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

    // -------------------------------------------------------------------------
    // Additional observation-only probes for the SVA set (BPU-A-012..036).
    // Wired in tb/uvm/core/tb_top.sv from existing IFU/EXU/pipe signals; nothing
    // here drives the DUT.
    // -------------------------------------------------------------------------

    // IFU queue / steer datapath
    logic        q_is_empty;
    logic        q_flush_req;
    logic        q_rd_vd, q_rd_hword, q_rd_none;
    logic        q_rd_squash, q_rd_squash3;
    logic [4:0]  q_rptr, q_wptr, q_rptr_next, q_wptr_next, q_ocpd_h;
    logic        q_wr_en, q_wr_full, q_wr_none;
    logic        q_steered_head, q_steered_rvclo_head, q_steered_straddle_head;
    logic [15:0] q_steered_vec, q_steered_rvclo_vec, q_steered_straddle_vec;
    logic        steer_resp, steer_rvclo_resp, steer_straddle_resp;
    logic        steer_unal_resp, straddle_tgt_unal_resp;
    logic        imem_resp_received, imem_resp_vd;
    logic        new_pc_unaligned, new_pc_unaligned_next;
    logic        stop_fetch;
    logic        imem_err_stop;    // IMEM error response stopping fetch (ifu_stop_req error term)

    // IFU steer-class internals
    logic        btb_dir_ok, btb_rvclo_fetch;
    logic        btb_straddle_steerable, btb_straddle_arm;
    logic        straddle_apply;
    logic [29:0] straddle_pend_tgt;
    logic        straddle_pend_unal;
    logic        bp_rvclo_pos, bp_straddle_pos;
    logic        bp_rvclo_squash, bp_straddle_squash;
    logic [31:0] bp_seq_pc, pc_new_i2;
    logic        ras_predict_vd, ibtb_predict_vd;

    // EXU resolve / train / redirect internals
    logic        exu_queue_vd;
    logic        exu_branch_req, exu_jump_req;
    logic        exu_sum2_op;          // 1 = REG_IMM (indirect), 0 = PC_IMM (direct)
    logic        exu_instr_rvc;
    logic        exu_exc_req;
    logic        instret;
    logic [31:0] exu_bp_index;         // carried BHT index (fetch-side), zero-extended
    logic        exu_bp_predicted_taken;
    logic        exu_bp_ras_vd, exu_bp_ibtb_vd;
    logic [31:0] exu_bp_ras_target, exu_bp_ibtb_target;
    logic [31:0] exu_inc_pc;
    logic        exu_pc_transfer;
    logic        mprf_w_req, csr_w_req, dmem_wr, csr_access_init;

    // IMEM handshake / protocol
    logic        imem_req, imem_ack;
    logic [31:0] imem_addr;
    logic [4:0]  imem_pend_cnt;

    // RVFI retire-stream tap (used for the TB perf-counter consistency check)
    logic        rvfi_valid;

    // -------------------------------------------------------------------------
    // Additional observation-only probes for the coverage model (CG-01..CG-13).
    // Wired in tb/uvm/core/tb_top.sv; nothing here drives the DUT.
    // -------------------------------------------------------------------------
    // Program-memory words at the fetch word (from the TB memory model; used to
    // classify the fetched transfer and assemble a word-straddling RVI instruction).
    logic [31:0] fetch_instr;
    logic [31:0] fetch_instr_next;
    // EXU queue fields for ABI call/return classification and illegal-mtval decode
    logic [4:0]  exu_rd_addr;
    logic [4:0]  exu_rs1_addr;
    // Trap / exception / fence / mret observation (functional coverage only)
    logic        exu_take_exc, exu_take_irq, exu_mret, exu_fencei;
    logic [3:0]  exu_exc_code;
    logic [31:0] exu_trap_val;
    // Fetch/data-memory wait events for stall coverage
    logic        imem_wait, dmem_wait;
endinterface
