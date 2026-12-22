// Formal integration miter for scr1_pipe_ifu — BPU-FV-007, 008, 009 (IFU side),
// 011, 014 (IFU side) and the IFU reset part of BPU-FV-012.
//
// The real RTL scr1_pipe_ifu.sv (plus its leaf predictors bht/btb/ibtb/ras and
// bpred) is instantiated unchanged; only representation/config copies are made
// by rtl_prepare.py:
//   - ifu       : unpacked queue/steer arrays -> packed (Yosys 0.71 cannot
//                 write member access on unpacked arrays)
//   - ifu_inc   : small predictor tables in the include (BHT 16, BTB 8, IBTB 8,
//                 RAS 4) — same configuration family as the leaf proofs
//   - btb/ibtb/ras : same representation copies as the leaf harnesses
// Internal signals are observed through probe wires connected after flatten.
//
// Environment assumptions (documented in REPORT.md):
//   A-env-1 : initial reset only (past_valid == 0 -> assume(!rst_n)).
//   A-env-2 : IMEM response only while a request is pending
//             (imem_resp_received -> imem_pnd_txns_cnt != 0).  Without it an
//             unconstrained memory could return responses that were never
//             requested and underflow the IFU pending-transaction counters.
//   A-env-3 : EXU trains only legal BTB classes (safe and rvclo disjoint).
//   A-env-4 : debug Program Buffer fetch (hdu2ifu_pbuf_fetch_i) is off.
//   A-env-5 : legal PC alignment — bit0 of every PC-valued input is 0
//             (RISC-V with RVC = 2-byte alignment; bit1 may be 1).  EXU masks
//             jump/branch targets with SCR1_JUMP_MASK=32'hFFFF_FFFE and bpred
//             immediates have LSB 0.  Without it the environment could inject
//             odd byte PCs (e.g. 0x3), which are out of contract.
//   A-env-6 : core-level stop_fetch / IDU contract.  pipe2ifu_stop_fetch_i =
//             wfi_run2halt | fetch_pbuf (pbuf off by A-env-4), so it is the WFI
//             run->halt pulse; while halted the EXU queue barrier keeps
//             idu2ifu_rdy_i=0 and fetch resumes only via an EXU new-PC redirect.
//   A-env-7 : EXU->IFU training coherence with the consumed instruction stream:
//             BTB/IBTB training pulses refer to a recently consumed instruction
//             (last HIST=6) with matching PC, and for BTB a matching target
//             (BPU predictor target = actual JAL/branch target) and class flags.
//             Excludes incoherent training (wrong target / phantom PC).
// All other inputs (IMEM data/ack/response, IDU ready outside halt, EXU
// redirect/training ranges) are completely arbitrary every cycle.
//
// Target configuration: built with -DSCR1_CFG_RV32IMC_MAX (same as the L2/UVM
// builds): SCR1_NO_DEC_STAGE is undefined, so the instruction bypass path
// (SCR1_BYPASS_RVI_RDATA_QUEUE) is not present.  The custom-config build
// (NO_DEC_STAGE defined) is the excluded F18/OI-02 configuration.
//
// All assertions below are BOUNDED (BMC depth set in run_integration.sh); they
// are not unbounded proofs unless induction succeeds and is reported as such.
`include "scr1_memif.svh"

module fv_ifu;
    localparam int unsigned XLEN       = 32;
    localparam int unsigned Q_HALF     = 8;   // SCR1_IFU_Q_SIZE_HALF (queue 4 words)
    localparam int unsigned PTR_W      = 4;   // SCR1_IFU_QUEUE_PTR_W
    localparam int unsigned OCPD_W     = 4;   // SCR1_IFU_Q_FREE_H_W
    localparam int unsigned TXN_W      = 3;   // SCR1_TXN_CNT_W
    localparam int unsigned BHT_IDX_W  = 4;   // SCR1_BP_BHT_IDX_W for BHT=16
    localparam int unsigned FIFO_W     = 8;   // SCR1_STEER_FIFO_DEPTH

    // ------------------------------------------------------------------
    // IFU interface
    // ------------------------------------------------------------------
    logic                        clk;
    logic                        rst_n;
    logic                        pipe2ifu_stop_fetch_i;

    logic                        imem2ifu_req_ack_i;
    logic                        ifu2imem_req_o;
    type_scr1_mem_cmd_e          ifu2imem_cmd_o;
    logic [XLEN-1:0]             ifu2imem_addr_o;
    logic [XLEN-1:0]             imem2ifu_rdata_i;
    type_scr1_mem_resp_e         imem2ifu_resp_i;

    logic                        exu2ifu_pc_new_req_i;
    logic [XLEN-1:0]             exu2ifu_pc_new_i;

    logic                        hdu2ifu_pbuf_fetch_i;
    logic                        ifu2hdu_pbuf_rdy_o;
    logic                        hdu2ifu_pbuf_vd_i;
    logic                        hdu2ifu_pbuf_err_i;
    logic [31:0]                 hdu2ifu_pbuf_instr_i;
`ifdef SCR1_CLKCTRL_EN
    logic                        ifu2pipe_imem_txns_pnd_o;
`endif

    logic                        idu2ifu_rdy_i;
    logic [XLEN-1:0]             ifu2idu_instr_o;
    logic                        ifu2idu_imem_err_o;
    logic                        ifu2idu_err_rvi_hi_o;
    logic                        ifu2idu_vd_o;

    logic                        ifu2exu_bp_ras_vd_o;
    logic [XLEN-1:0]             ifu2exu_bp_ras_target_o;
    logic                        ifu2exu_bp_predicted_taken_o;
    logic [BHT_IDX_W-1:0]        ifu2exu_bp_index_o;
    logic                        exu2ifu_bp_upd_vd_i;
    logic [BHT_IDX_W-1:0]        exu2ifu_bp_upd_index_i;
    logic                        exu2ifu_bp_upd_taken_i;

    logic                        exu2ifu_bp_btb_upd_vd_i;
    logic [XLEN-1:0]             exu2ifu_bp_btb_upd_pc_i;
    logic [XLEN-1:0]             exu2ifu_bp_btb_upd_target_i;
    logic                        exu2ifu_bp_btb_upd_safe_i;
    logic                        exu2ifu_bp_btb_upd_is_cond_i;
    logic                        exu2ifu_bp_btb_upd_rvclo_i;

    logic                        ifu2exu_bp_ibtb_vd_o;
    logic [XLEN-1:0]             ifu2exu_bp_ibtb_target_o;
    logic                        exu2ifu_bp_ibtb_upd_vd_i;
    logic [XLEN-1:0]             exu2ifu_bp_ibtb_upd_pc_i;
    logic [XLEN-1:0]             exu2ifu_bp_ibtb_upd_target_i;

    scr1_pipe_ifu dut (
        .rst_n                        (rst_n),
        .clk                          (clk),
        .pipe2ifu_stop_fetch_i        (pipe2ifu_stop_fetch_i),
        .imem2ifu_req_ack_i           (imem2ifu_req_ack_i),
        .ifu2imem_req_o               (ifu2imem_req_o),
        .ifu2imem_cmd_o               (ifu2imem_cmd_o),
        .ifu2imem_addr_o              (ifu2imem_addr_o),
        .imem2ifu_rdata_i             (imem2ifu_rdata_i),
        .imem2ifu_resp_i              (imem2ifu_resp_i),
        .exu2ifu_pc_new_req_i         (exu2ifu_pc_new_req_i),
        .exu2ifu_pc_new_i             (exu2ifu_pc_new_i),
        .hdu2ifu_pbuf_fetch_i         (hdu2ifu_pbuf_fetch_i),
        .ifu2hdu_pbuf_rdy_o           (ifu2hdu_pbuf_rdy_o),
        .hdu2ifu_pbuf_vd_i            (hdu2ifu_pbuf_vd_i),
        .hdu2ifu_pbuf_err_i           (hdu2ifu_pbuf_err_i),
        .hdu2ifu_pbuf_instr_i         (hdu2ifu_pbuf_instr_i),
`ifdef SCR1_CLKCTRL_EN
        .ifu2pipe_imem_txns_pnd_o     (ifu2pipe_imem_txns_pnd_o),
`endif
        .idu2ifu_rdy_i                (idu2ifu_rdy_i),
        .ifu2idu_instr_o              (ifu2idu_instr_o),
        .ifu2idu_imem_err_o           (ifu2idu_imem_err_o),
        .ifu2idu_err_rvi_hi_o         (ifu2idu_err_rvi_hi_o),
        .ifu2idu_vd_o                 (ifu2idu_vd_o),
        .ifu2exu_bp_ras_vd_o          (ifu2exu_bp_ras_vd_o),
        .ifu2exu_bp_ras_target_o      (ifu2exu_bp_ras_target_o),
        .ifu2exu_bp_predicted_taken_o (ifu2exu_bp_predicted_taken_o),
        .ifu2exu_bp_index_o           (ifu2exu_bp_index_o),
        .exu2ifu_bp_upd_vd_i          (exu2ifu_bp_upd_vd_i),
        .exu2ifu_bp_upd_index_i       (exu2ifu_bp_upd_index_i),
        .exu2ifu_bp_upd_taken_i       (exu2ifu_bp_upd_taken_i),
        .exu2ifu_bp_btb_upd_vd_i      (exu2ifu_bp_btb_upd_vd_i),
        .exu2ifu_bp_btb_upd_pc_i      (exu2ifu_bp_btb_upd_pc_i),
        .exu2ifu_bp_btb_upd_target_i  (exu2ifu_bp_btb_upd_target_i),
        .exu2ifu_bp_btb_upd_safe_i    (exu2ifu_bp_btb_upd_safe_i),
        .exu2ifu_bp_btb_upd_is_cond_i (exu2ifu_bp_btb_upd_is_cond_i),
        .exu2ifu_bp_btb_upd_rvclo_i   (exu2ifu_bp_btb_upd_rvclo_i),
        .exu2ifu_fencei_i             (1'b0),   // D-02/OI-13: flush path is SMC-tested, not in this integration proof
        .ifu2exu_bp_ibtb_vd_o         (ifu2exu_bp_ibtb_vd_o),
        .ifu2exu_bp_ibtb_target_o     (ifu2exu_bp_ibtb_target_o),
        .exu2ifu_bp_ibtb_upd_vd_i     (exu2ifu_bp_ibtb_upd_vd_i),
        .exu2ifu_bp_ibtb_upd_pc_i     (exu2ifu_bp_ibtb_upd_pc_i),
        .exu2ifu_bp_ibtb_upd_target_i (exu2ifu_bp_ibtb_upd_target_i)
    );

    // ------------------------------------------------------------------
    // Observation probes (connected to dut.<signal> after flatten)
    // ------------------------------------------------------------------
    logic                  probe_bp_redirect_req;
    logic                  probe_bp_steer_misfetch;
    logic                  probe_bp_steer_commit;
    logic                  probe_btb_steer_req;
    logic                  probe_btb_straddle_arm;
    logic                  probe_straddle_pend_ff;
    logic                  probe_straddle_apply;
    logic                  probe_bp_rvclo_squash;
    logic                  probe_bp_straddle_squash;
    logic                  probe_pc_new_req_i2;
    logic [XLEN-1:0]       probe_pc_new_i2;
    logic [XLEN-1:0]       probe_ifu_head_pc;
    logic [XLEN-1:0]       probe_bp_seq_pc;
    logic [XLEN-1:0]       probe_bp_any_target;
    logic [XLEN-1:0]       probe_bp_predict_pc;
    logic                  probe_btb_hit_fetch;
    logic                  probe_btb_rvclo_fetch;
    logic                  probe_btb_safe_fetch;
    logic                  probe_btb_is_cond_fetch;
    logic                  probe_btb_dir_ok;
    logic                  probe_entered_high_ff;
    logic                  probe_imem_handshake_done;
    logic                  probe_imem_resp_received;
    logic                  probe_ifu_fsm_fetch;
    logic [OCPD_W-1:0]     probe_q_ocpd_h;
    logic [PTR_W-1:0]      probe_q_wptr;
    logic [PTR_W-1:0]      probe_q_rptr;
    logic [PTR_W-1:0]      probe_q_rptr_next;
    logic [PTR_W-1:0]      probe_q_wptr_next;
    logic                  probe_q_is_empty;
    logic                  probe_q_flush_req;
    logic                  probe_q_wr_en;
    logic                  probe_q_wr_full;
    logic                  probe_q_rd_vd;
    logic                  probe_q_rd_hword;
    logic                  probe_q_head_is_rvc;
    logic                  probe_q_head_is_rvi;
    logic                  probe_bp_instr_consumed;
    logic                  probe_ifu_head_pc_upd;
    logic                  probe_steer_resp;
    logic                  probe_steer_rvclo_resp;
    logic                  probe_steer_straddle_resp;
    logic [FIFO_W-1:0]     probe_steer_fifo;
    logic [FIFO_W-1:0]     probe_steer_fifo_rvclo;
    logic [FIFO_W-1:0]     probe_steer_fifo_straddle;
    logic [2:0]            probe_steer_fifo_wptr;
    logic                  probe_q_steered_head;
    logic                  probe_q_steered_rvclo_head;
    logic                  probe_q_steered_straddle_head;
    logic                  probe_bp_rvclo_pos;
    logic                  probe_bp_straddle_pos;
    logic                  probe_bp_steer_hit;
    logic                  probe_bp_is_branch;
    logic                  probe_bp_predict_taken;
    logic                  probe_bp_ends_on_word;
    logic [XLEN-1:0]       probe_btb_target_fetch;
    logic [XLEN-3:0]       probe_straddle_pend_tgt_ff;
    logic                  probe_straddle_pend_unal_ff;
    logic [XLEN-3:0]       probe_imem_addr_ff;
    logic [TXN_W-1:0]      probe_imem_pnd_txns_cnt;
    logic [TXN_W-1:0]      probe_imem_resp_discard_cnt;
    logic                  probe_new_pc_unaligned_ff;

    // ------------------------------------------------------------------
    // Reset-history assumption (A-env-1) and environment assumption (A-env-2)
    // ------------------------------------------------------------------
    logic past_valid;
    initial past_valid = 1'b0;
    always @(posedge clk) past_valid <= 1'b1;
    always @(*) if (!past_valid) assume(!rst_n);

    // A-env-2: memory answers only for a request that is pending.
    always @(*) begin
        if (past_valid && rst_n)
            assume (!(probe_imem_resp_received && (probe_imem_pnd_txns_cnt == '0)));
    end

`ifndef FV_IFU_ALLOW_PBUF
    // A-env-4 (scope): the HDU program-buffer fetch path is a debug-only
    // instruction source and is not exercised in the BPU integration run.
    // When it is asserted the pbuf instruction is presented at ifu2idu while
    // the head queue is empty; the head-side steer flags belong to the queue
    // entry, so this run keeps pbuf fetch off (see REPORT.md section 5).
    always @(*) begin
        if (past_valid && rst_n)
            assume (!hdu2ifu_pbuf_fetch_i);
    end
`endif

    // A-env-5: legal PC alignment.  RISC-V with RVC has 2-byte instruction
    // alignment, i.e. PC bit0 is always 0 (bit1 may be 1: RVI at an odd half or
    // an unaligned-to-word target, both legal).  RTL evidence:
    //   - scr1_pipe_exu.sv:204,805,844: jump/branch target =
    //     ialu_addr_res & SCR1_JUMP_MASK where SCR1_JUMP_MASK = 32'hFFFF_FFFE;
    //   - scr1_pipe_bpred.sv:64-70,111: branch/jump immediates carry LSB 0, so
    //     bp_predict_pc = head_pc + even;
    //   - BTB/IBTB training PC/target and RAS link come from retired PCs/targets.
    // Out-of-contract inputs with bit0=1 (e.g. EXU redirect to 0x3) are excluded.
    // Bits [1:0] are NOT forced to 0: halfword (bit1=1) targets are legal.
    always @(*) begin
        if (past_valid && rst_n) begin
            assume (!exu2ifu_pc_new_i[0]);
            assume (!exu2ifu_bp_btb_upd_pc_i[0]);
            assume (!exu2ifu_bp_btb_upd_target_i[0]);
            assume (!exu2ifu_bp_ibtb_upd_pc_i[0]);
            assume (!exu2ifu_bp_ibtb_upd_target_i[0]);
        end
    end

    // A-env-6: core-level stop_fetch / IDU contract.
    // scr1_pipe_top.sv:304-307: pipe2ifu_stop_fetch_i = wfi_run2halt | fetch_pbuf,
    // and hdu2ifu_pbuf_fetch_i is the same fetch_pbuf signal (top:345,486,827).
    // With A-env-4 (pbuf off) stop_fetch can only be the one-cycle WFI run->halt
    // transition: exu2pipe_wfi_run2halt_o = wfi_halt_req (scr1_pipe_exu.sv:732).
    // While the WFI halt is active the EXU queue barrier keeps exu2idu_rdy_o = 0
    // (scr1_pipe_exu.sv:385,1025), hence idu2ifu_rdy_i = 0; fetch resumes only
    // via an EXU new-PC redirect (wfi_run_start_ff -> exu2ifu_pc_new_o =
    // pc_curr_ff, scr1_pipe_exu.sv:802).  So after a stop_fetch pulse no
    // instruction is consumed until the next EXU redirect.
    logic stop_hold;
    always @(posedge clk) begin
        if (!rst_n) stop_hold <= 1'b0;
        else if (exu2ifu_pc_new_req_i) stop_hold <= 1'b0;
        else if (pipe2ifu_stop_fetch_i) stop_hold <= 1'b1;
    end
    always @(*) begin
        if (past_valid && rst_n && (stop_hold || pipe2ifu_stop_fetch_i))
            assume (!idu2ifu_rdy_i);
    end

    // A-env-7: EXU->IFU training coherence with the consumed instruction stream.
    // In the core, EXU trains on a retired instruction (scr1_pipe_exu.sv:934-957):
    //   btb_upd_pc = pc_curr_ff, btb_upd_target = jb_new_pc = resolved target,
    //   safe = ~(pc[1] ^ instr_rvc), rvclo = instr_rvc & ~pc[1],
    //   is_cond = branch_req;  ibtb: up_dc = pc_curr_ff, target = jb_new_pc.
    // For a direct JAL/branch jb_new_pc is PC + immediate, i.e. exactly the
    // IFU predictor target (bp_predict_pc) of the same fetched instruction.
    // The harness therefore records the last HIST consumed instructions
    // (pc, predictor target, class) and requires every BTB/IBTB training pulse
    // to refer to one of them with a matching target/class.  This excludes
    // incoherent training (e.g. BTB target != actual JAL target at that PC,
    // or training for a PC that was never fetched/consumed).  Self-modifying
    // code (stale BTB entry after the instruction word changes) is out of
    // scope: RISC-V requires fence.i for instruction-stream coherence.
    localparam int unsigned HIST = 6;
    logic [HIST-1:0]              h_valid;
    logic [HIST-1:0][XLEN-1:0]    h_pc;
    logic [HIST-1:0][XLEN-1:0]    h_pred_pc;
    logic [HIST-1:0]              h_is_branch;
    logic [HIST-1:0]              h_is_cond;
    logic [HIST-1:0]              h_is_ind;
    logic [HIST-1:0]              h_rvc;
    integer hk, hi;

    // Instruction decode of the currently presented instruction (for class
    // flags of the training event); bpred's bp_is_branch covers direct
    // JAL/branch in RVI and RVC.
    logic cur_is_cond, cur_is_ind;
    assign cur_is_cond = !probe_q_head_is_rvc
                       ? (ifu2idu_instr_o[6:0] == 7'b1100011)
                       : ((ifu2idu_instr_o[1:0] == 2'b01)
                          && ((ifu2idu_instr_o[14:12] == 3'b110) || (ifu2idu_instr_o[14:12] == 3'b111)));
    assign cur_is_ind  = !probe_q_head_is_rvc
                       ? (ifu2idu_instr_o[6:0] == 7'b1100111)
                       : ((ifu2idu_instr_o[1:0] == 2'b10) && (ifu2idu_instr_o[14:12] == 3'b100)
                          && (ifu2idu_instr_o[6:2] == 5'd0) && (ifu2idu_instr_o[11:7] != 5'd0));

    always @(posedge clk) begin
        if (!rst_n) begin
            h_valid <= '0;
        end else begin
            h_valid <= {h_valid[HIST-2:0], probe_bp_instr_consumed};
            for (hk = HIST-1; hk > 0; hk = hk - 1) begin
                h_pc[hk]        <= h_pc[hk-1];
                h_pred_pc[hk]   <= h_pred_pc[hk-1];
                h_is_branch[hk] <= h_is_branch[hk-1];
                h_is_cond[hk]   <= h_is_cond[hk-1];
                h_is_ind[hk]    <= h_is_ind[hk-1];
                h_rvc[hk]       <= h_rvc[hk-1];
            end
            h_pc[0]        <= probe_ifu_head_pc;
            h_pred_pc[0]   <= probe_bp_predict_pc;
            h_is_branch[0] <= probe_bp_is_branch;
            h_is_cond[0]   <= cur_is_cond;
            h_is_ind[0]    <= cur_is_ind;
            h_rvc[0]       <= probe_q_head_is_rvc;
        end
    end

    logic btb_train_ok, ibtb_train_ok;
    always @(*) begin
        btb_train_ok  = 1'b0;
        ibtb_train_ok = 1'b0;
        // same-cycle candidate (conservative: allowed, still coherent)
        if (probe_bp_instr_consumed && probe_bp_is_branch
            && (probe_ifu_head_pc == exu2ifu_bp_btb_upd_pc_i)
            && (probe_bp_predict_pc == exu2ifu_bp_btb_upd_target_i)
            && (exu2ifu_bp_btb_upd_is_cond_i == cur_is_cond)
            && (exu2ifu_bp_btb_upd_safe_i == ~(probe_ifu_head_pc[1] ^ probe_q_head_is_rvc))
            && (exu2ifu_bp_btb_upd_rvclo_i == (probe_q_head_is_rvc && !probe_ifu_head_pc[1])))
            btb_train_ok = 1'b1;
        if (probe_bp_instr_consumed && cur_is_ind
            && (probe_ifu_head_pc == exu2ifu_bp_ibtb_upd_pc_i))
            ibtb_train_ok = 1'b1;
        for (hi = 0; hi < HIST; hi = hi + 1) begin
            if (h_valid[hi] && h_is_branch[hi]
                && (h_pc[hi] == exu2ifu_bp_btb_upd_pc_i)
                && (h_pred_pc[hi] == exu2ifu_bp_btb_upd_target_i)
                && (exu2ifu_bp_btb_upd_is_cond_i == h_is_cond[hi])
                && (exu2ifu_bp_btb_upd_safe_i == ~(exu2ifu_bp_btb_upd_pc_i[1] ^ h_rvc[hi]))
                && (exu2ifu_bp_btb_upd_rvclo_i == (h_rvc[hi] && !exu2ifu_bp_btb_upd_pc_i[1])))
                btb_train_ok = 1'b1;
            if (h_valid[hi] && h_is_ind[hi] && (h_pc[hi] == exu2ifu_bp_ibtb_upd_pc_i))
                ibtb_train_ok = 1'b1;
        end
    end
    always @(*) begin
        if (past_valid && rst_n) begin
            assume (!exu2ifu_bp_btb_upd_vd_i  || btb_train_ok);
            assume (!exu2ifu_bp_ibtb_upd_vd_i || ibtb_train_ok);
        end
    end

    // A-env-3: EXU trains only legal branch classes: the "ends on a word
    // boundary" (safe) and "RVC in the low half" (rvclo) flags are disjoint
    // (an RVC branch in the low half ends at offset 2, not on a word boundary;
    // straddle class is safe=0, rvclo=0).  Without this an illegal training
    // word with safe=rvclo=1 turns a rvclo entry into a safe-class steer.
    always @(*) begin
        if (past_valid && rst_n)
            assume (!(exu2ifu_bp_btb_upd_vd_i && exu2ifu_bp_btb_upd_safe_i
                      && exu2ifu_bp_btb_upd_rvclo_i));
    end

    logic rst_d;
    always @(posedge clk) rst_d <= !rst_n;

    // Previous-cycle captures for temporal checks
    logic                  prev_rst_n;
    logic                  prev_exu_req;
    logic [XLEN-1:0]       prev_exu_pc;
    logic                  prev_bp_redirect_req;
    logic                  prev_bp_steer_misfetch;
    logic                  prev_bp_steer_commit;
    logic [XLEN-1:0]       prev_bp_seq_pc;
    logic [XLEN-1:0]       prev_bp_any_target;
    logic [XLEN-1:0]       prev_bp_predict_pc;
    logic                  prev_head_upd;
    logic [XLEN-1:0]       prev_head_pc;
    logic                  prev_pc_new_req_i2;
    logic [XLEN-1:0]       prev_pc_new_i2;
    logic                  prev_straddle_arm;
    logic                  prev_straddle_apply;
    logic                  prev_straddle_pend;
    logic                  prev_straddle_unal;
    logic [XLEN-1:0]       prev_btb_target_fetch;
    logic                  prev_imem_hs;
    logic                  prev_btb_steer_req;
    logic                  prev_btb_rvclo_fetch;
    logic                  prev_btb_straddle_arm;
    logic [2:0]            prev_steer_wptr;
    logic                  prev_imem_resp_discard_req;

    always @(posedge clk) begin
        prev_rst_n                    <= rst_n;
        prev_exu_req                  <= exu2ifu_pc_new_req_i;
        prev_exu_pc                   <= exu2ifu_pc_new_i;
        prev_bp_redirect_req          <= probe_bp_redirect_req;
        prev_bp_steer_misfetch        <= probe_bp_steer_misfetch;
        prev_bp_steer_commit          <= probe_bp_steer_commit;
        prev_bp_seq_pc                <= probe_bp_seq_pc;
        prev_bp_any_target            <= probe_bp_any_target;
        prev_bp_predict_pc            <= probe_bp_predict_pc;
        prev_head_upd                 <= probe_ifu_head_pc_upd;
        prev_head_pc                  <= probe_ifu_head_pc;
        prev_pc_new_req_i2            <= probe_pc_new_req_i2;
        prev_pc_new_i2                <= probe_pc_new_i2;
        prev_straddle_arm             <= probe_btb_straddle_arm;
        prev_straddle_apply           <= probe_straddle_apply;
        prev_straddle_pend            <= probe_straddle_pend_ff;
        prev_straddle_unal            <= probe_straddle_pend_unal_ff;
        prev_btb_target_fetch         <= probe_btb_target_fetch;
        prev_imem_hs                  <= probe_imem_handshake_done;
        prev_btb_steer_req            <= probe_btb_steer_req;
        prev_btb_rvclo_fetch          <= probe_btb_rvclo_fetch;
        prev_btb_straddle_arm         <= probe_btb_straddle_arm;
        prev_steer_wptr               <= probe_steer_fifo_wptr;
        prev_imem_resp_discard_req    <= |probe_imem_resp_discard_cnt;
    end

    // ------------------------------------------------------------------
    // Assertions (all checked when past_valid && rst_n)
    // ------------------------------------------------------------------
    // FV-007 / A-012: a steer request implies all steer conditions; never on
    // any redirect (EXU or predictor), never while a straddle redirect pends.
    // (Implications are written as !A || B: Yosys 0.71's immediate-assert
    // parser does not accept the "->" operator.)
    always @(posedge clk) begin
        if (past_valid && rst_n) begin
            assert (!probe_btb_steer_req || (probe_btb_hit_fetch
                    && ((probe_btb_safe_fetch || probe_btb_rvclo_fetch)
                        && !probe_entered_high_ff)
                    && probe_btb_dir_ok && probe_imem_handshake_done && probe_ifu_fsm_fetch
                    && !probe_pc_new_req_i2 && !probe_straddle_pend_ff));
            assert (!probe_btb_steer_req || !exu2ifu_pc_new_req_i);
            assert (!probe_btb_steer_req || !probe_bp_redirect_req);
            assert (!probe_btb_steer_req || !probe_btb_straddle_arm);
            // A-017: EXU redirect wins over predictor redirect and any steer.
            assert (!exu2ifu_pc_new_req_i || (!probe_bp_redirect_req && !probe_btb_steer_req
                    && !probe_btb_straddle_arm && !probe_straddle_apply));

            // FV-008: EXU redirect wins the new-PC arbitration and target mux.
            assert (!exu2ifu_pc_new_req_i || probe_pc_new_req_i2);
            assert (!exu2ifu_pc_new_req_i || (probe_pc_new_i2 == exu2ifu_pc_new_i));
            assert (exu2ifu_pc_new_req_i || (probe_pc_new_req_i2 == probe_bp_redirect_req));
            assert (exu2ifu_pc_new_req_i || (probe_pc_new_i2 == (probe_bp_steer_misfetch
                    ? probe_bp_seq_pc : probe_bp_any_target)));
            // predictor redirect / redirect-target selection
            assert (!probe_bp_redirect_req || probe_bp_instr_consumed);
            assert (!(probe_bp_redirect_req && probe_bp_steer_misfetch) || (probe_pc_new_i2 == probe_bp_seq_pc));
            assert (!(probe_bp_redirect_req && !probe_bp_steer_misfetch) || (probe_pc_new_i2 == probe_bp_any_target));
            assert (!(probe_bp_steer_commit && !exu2ifu_pc_new_req_i) || !probe_bp_redirect_req);

            // A-env-5 consistency: all PC-valued internal outputs stay
            // halfword aligned (bit0=0); fetch addresses are word aligned.
            assert (!probe_ifu_head_pc[0]);
            assert (!probe_pc_new_i2[0]);
            assert (!probe_bp_any_target[0]);
            assert (!probe_bp_predict_pc[0]);
            assert (!probe_bp_seq_pc[0]);
            // BTB/IBTB data arrays are not reset: target fields are only
            // meaningful on a hit (valid & tag match), when they come from a
            // legal even training target.
            assert (!probe_btb_hit_fetch || !probe_btb_target_fetch[0]);
            assert (!ifu2exu_bp_ras_target_o[0]);
            assert (!ifu2exu_bp_ibtb_vd_o || !ifu2exu_bp_ibtb_target_o[0]);
            assert (!ifu2imem_addr_o[0] && !ifu2imem_addr_o[1]);

            // FV-011: queue bounds and head-PC shadow soundness.
            assert (!(probe_q_ocpd_h > Q_HALF));
            assert (probe_q_is_empty == (probe_q_wptr == probe_q_rptr));
            assert (probe_q_ocpd_h == OCPD_W'(probe_q_wptr - probe_q_rptr));
            assert (!probe_q_wr_en || !probe_q_flush_req);
            assert (!probe_q_rd_vd || (!probe_q_is_empty && ifu2idu_vd_o && idu2ifu_rdy_i));

            // FV-014: steer class gating and commit/squash consistency.
            // straddle arm conditions
            assert (!probe_btb_straddle_arm || (probe_btb_hit_fetch && !probe_btb_safe_fetch
                    && !probe_btb_rvclo_fetch && probe_btb_dir_ok && probe_imem_handshake_done
                    && probe_ifu_fsm_fetch && !probe_pc_new_req_i2 && !probe_straddle_pend_ff));
            // rvclo gate: never steer the high-half entry of a word
            assert (!(probe_btb_steer_req && probe_btb_rvclo_fetch) || !probe_entered_high_ff);
            // D-01/OI-11 / A-037: safe-class steer is suppressed on high-half entry too
            assert (!(probe_btb_steer_req && probe_btb_safe_fetch) || !probe_entered_high_ff);
            assert (!(probe_btb_steer_req && probe_btb_rvclo_fetch) || (probe_btb_hit_fetch
                    && probe_btb_dir_ok && probe_imem_handshake_done && probe_ifu_fsm_fetch
                    && !exu2ifu_pc_new_req_i));
            // pending straddle redirect blocks new steers/arms
            assert (!probe_straddle_pend_ff || (!probe_btb_steer_req && !probe_btb_straddle_arm));
            assert (!probe_straddle_apply || (probe_straddle_pend_ff && probe_imem_handshake_done
                    && !probe_pc_new_req_i2));
            // commit/squash class predicates
            assert (!probe_bp_rvclo_squash || (probe_bp_steer_commit && probe_bp_instr_consumed
                    && probe_q_head_is_rvc && !probe_ifu_head_pc[1]
                    && probe_q_steered_rvclo_head && probe_bp_is_branch && probe_bp_predict_taken));
            assert (!probe_bp_straddle_squash || (probe_bp_steer_commit && probe_bp_instr_consumed
                    && probe_q_head_is_rvi && probe_ifu_head_pc[1]
                    && probe_q_steered_straddle_head && probe_bp_is_branch && probe_bp_predict_taken));
            assert (!(probe_bp_rvclo_squash && probe_bp_straddle_squash));
            // A-036 (with a stop-fetch in the same cycle the queue flush wins;
            // the consumed head is already gone, so only check when not flushing)
            assert (!(probe_bp_rvclo_squash && !probe_q_flush_req)
                    || (probe_q_rptr_next == PTR_W'(probe_q_rptr + 4'd2)));
            assert (!(probe_bp_straddle_squash && !probe_q_flush_req)
                    || (probe_q_rptr_next == PTR_W'(probe_q_rptr + 4'd3)));
            assert (!probe_bp_steer_hit || (probe_bp_instr_consumed && probe_bp_is_branch));

            // --- FV-014 (extended): safe-class steer commit, class flags and
            // priority/abort gating on the real IFU RTL equations. ---
            // Class flags stored per queue halfword are one-hot: a word was
            // steered for at most one of SAFE (main flag), RVCLO or STRADDLE.
            assert (!(probe_q_steered_head && probe_q_steered_rvclo_head));
            assert (!(probe_q_steered_head && probe_q_steered_straddle_head));
            assert (!(probe_q_steered_rvclo_head && probe_q_steered_straddle_head));
            // Independent expressions for the RTL classification helpers.
            assert (probe_bp_ends_on_word == ~(probe_ifu_head_pc[1] ^ probe_q_head_is_rvc));
            assert (probe_bp_rvclo_pos == (probe_q_steered_rvclo_head
                    && probe_q_head_is_rvc && !probe_ifu_head_pc[1]));
            assert (probe_bp_straddle_pos == (probe_q_steered_straddle_head
                    && probe_q_head_is_rvi && probe_ifu_head_pc[1]));
            // bp_steer_hit is exactly a steered class position at a consumed
            // branch; commit (predictor taken) and misfetch (not taken) partition
            // it.  SAFE commit requires the main flag AND ends-on-word position;
            // RVCLO/STRADDLE require their own flag AND matching head position.
            assert (probe_bp_steer_hit == (((probe_q_steered_head && probe_bp_ends_on_word)
                    || (probe_q_steered_rvclo_head && probe_q_head_is_rvc && !probe_ifu_head_pc[1])
                    || (probe_q_steered_straddle_head && probe_q_head_is_rvi && probe_ifu_head_pc[1]))
                    && probe_bp_is_branch && probe_bp_instr_consumed));
            assert (probe_bp_steer_commit == (probe_bp_steer_hit && probe_bp_predict_taken));
            assert (probe_bp_steer_misfetch == (probe_bp_steer_hit && !probe_bp_predict_taken));
            assert (probe_bp_rvclo_squash == (probe_bp_steer_commit
                    && probe_q_steered_rvclo_head && probe_q_head_is_rvc && !probe_ifu_head_pc[1]));
            assert (probe_bp_straddle_squash == (probe_bp_steer_commit
                    && probe_q_steered_straddle_head && probe_q_head_is_rvi && probe_ifu_head_pc[1]));
            // SAFE-class commit: a commit on the main (safe) flag always ends on
            // a word boundary (never at the rvclo/straddle position) and never
            // co-fires with an rvclo/straddle squash.
            assert (!(probe_bp_steer_commit && probe_q_steered_head)
                    || (probe_bp_ends_on_word && !probe_bp_rvclo_squash
                        && !probe_bp_straddle_squash));
            // Commit class selection is exhaustive: SAFE, RVCLO or STRADDLE.
            assert (!probe_bp_steer_commit || (probe_q_steered_head
                    || probe_bp_rvclo_squash || probe_bp_straddle_squash));
            // Commit advance semantics: SAFE commit consumes the normal instruction
            // size (RVI at the even half +2, RVC at the odd half +1); RVCLO commit
            // squashes the co-resident upper half and advances +2; STRADDLE commit
            // advances +3.  A flush in the same cycle wins (q_rptr_next = 0).
            assert (!(probe_bp_steer_commit && !probe_bp_rvclo_squash
                      && !probe_bp_straddle_squash && !probe_q_flush_req)
                    || (probe_q_rptr_next == PTR_W'(probe_q_rptr
                            + (probe_q_rd_hword ? 4'd1 : 4'd2))));
            // Steer-misfetch is a predictor redirect to the sequential fall-
            // through unless an EXU redirect wins in the same cycle; a commit
            // never flushes on its own.
            assert (!probe_bp_steer_misfetch || exu2ifu_pc_new_req_i || probe_bp_redirect_req);
            assert (!(probe_bp_steer_misfetch && !exu2ifu_pc_new_req_i)
                    || (probe_bp_redirect_req && (probe_pc_new_i2 == probe_bp_seq_pc)));
            assert (!(probe_bp_redirect_req && probe_bp_steer_commit));
            assert (!probe_bp_redirect_req || (probe_bp_instr_consumed && !exu2ifu_pc_new_req_i));
        end
    end

    // Fetch-address value expected one cycle after a new-PC request.
    //  - custom config (SCR1_NEW_PC_REG defined): imem_addr_next = pc[31:2];
    //  - target RV32IMC_MAX (SCR1_NEW_PC_REG undefined): the redirect-cycle
    //    handshake (if any) advances the address by one additional word:
    //    imem_addr_next = pc[31:2] + imem_handshake_done.
    // Mask to the 30-bit word address (imem_addr_ff is [31:2]; the addition in
    // the RTL is 30-bit and wraps, e.g. 0x3fffffff + 1 -> 0).
`ifdef SCR1_NEW_PC_REG
  `define FV_REDIR_ADDR(pc) (((pc) >> 2) & 32'h3FFF_FFFF)
`else
  `define FV_REDIR_ADDR(pc) ((((pc) >> 2) + prev_imem_hs) & 32'h3FFF_FFFF)
`endif

    // Temporal checks (one cycle after the captured event), guarded by
    // prev_rst_n so a reset in the previous cycle does not count.
    always @(posedge clk) begin
        if (past_valid && rst_n && prev_rst_n) begin
            // FV-009: EXU redirect is never lost — the head PC and fetch
            // address adopt the EXU target and the queue is flushed.
            if (prev_exu_req) begin
                assert (probe_ifu_head_pc == prev_exu_pc);
                assert (probe_q_is_empty);
                assert (probe_imem_addr_ff == `FV_REDIR_ADDR(prev_exu_pc));
            end
            // FV-011: head-PC shadow update rule (priority matches RTL mux).
            if (prev_head_upd) begin
                assert (probe_ifu_head_pc == (prev_exu_req ? prev_exu_pc
                        : prev_bp_redirect_req ? (prev_bp_steer_misfetch ? prev_bp_seq_pc : prev_bp_any_target)
                        : prev_bp_steer_commit ? prev_bp_predict_pc
                                               : prev_bp_seq_pc));
            end else begin
                assert (probe_ifu_head_pc == prev_head_pc);
            end
            // any new-PC request flushes the queue and redirects fetch
            if (prev_pc_new_req_i2) begin
                assert (probe_q_is_empty);
                assert (probe_q_wptr == '0 && probe_q_rptr == '0);
                assert (probe_imem_addr_ff == `FV_REDIR_ADDR(prev_pc_new_i2));
                assert (!probe_straddle_pend_ff);
            end
            // FV-014: delayed straddle arm/apply and redirect-clear semantics.
            if (prev_straddle_arm) begin
                assert (probe_straddle_pend_ff);
                assert (probe_straddle_pend_tgt_ff == prev_btb_target_fetch[XLEN-1:2]);
                assert (probe_straddle_pend_unal_ff == prev_btb_target_fetch[1]);
            end
            if (prev_straddle_apply) assert (!probe_straddle_pend_ff);
            if (prev_straddle_pend && !prev_pc_new_req_i2 && !prev_imem_hs)
                assert (probe_straddle_pend_ff);
            // FV-014: the steer FIFO slot written at the request handshake
            // carries the exact class flags (main = SAFE steer only, rvclo and
            // straddle on their own slots).
            if (prev_imem_hs) begin
                assert (probe_steer_fifo[prev_steer_wptr]
                        == (prev_btb_steer_req && !prev_btb_rvclo_fetch));
                assert (probe_steer_fifo_rvclo[prev_steer_wptr]
                        == (prev_btb_steer_req && prev_btb_rvclo_fetch));
                assert (probe_steer_fifo_straddle[prev_steer_wptr]
                        == prev_btb_straddle_arm);
            end
        end
    end

    // FV-012 (IFU reset part): reset clears the IFU visible control state.
    always @(posedge clk) begin
        if (past_valid && rst_d) begin
            assert (probe_ifu_head_pc == '0);
            assert (probe_q_is_empty);
            assert (probe_q_wptr == '0 && probe_q_rptr == '0);
            assert (!probe_straddle_pend_ff);
            // NOTE: ifu2idu_vd_o is combinational (IMEM bypass / HDU pbuf), so it
            // is not required to be 0 right after reset.
        end
    end

    // ------------------------------------------------------------------
    // Covers (non-vacuity under the same assumptions)
    // ------------------------------------------------------------------
    always @(posedge clk) begin
        if (past_valid && rst_n) begin
            cover (probe_btb_steer_req && probe_btb_safe_fetch);
            cover (probe_btb_steer_req && probe_btb_rvclo_fetch);
            cover (probe_btb_straddle_arm);
            cover (probe_straddle_pend_ff);
            cover (probe_straddle_apply);
            cover (probe_bp_steer_commit && probe_bp_rvclo_squash);
            cover (probe_bp_steer_commit && probe_bp_straddle_squash);
            cover (probe_bp_steer_misfetch && probe_bp_redirect_req);
            cover (probe_pc_new_req_i2 && exu2ifu_pc_new_req_i);
            cover (probe_q_is_empty && probe_q_wr_en);
            cover (probe_q_ocpd_h == Q_HALF);
            cover (probe_straddle_pend_ff && probe_imem_handshake_done && !probe_pc_new_req_i2);
            cover (probe_ifu_head_pc[1] && !probe_ifu_head_pc[0]);  // legal odd-half PC reachable
            // FV-014 extended: SAFE commit, RVCLO commit (+2), STRADDLE commit
            // (+3), and EXU-redirect priority over a steer commit.
            cover (probe_bp_steer_commit && probe_q_steered_head && probe_bp_ends_on_word
                   && !probe_bp_rvclo_squash && !probe_bp_straddle_squash);
            cover (probe_bp_rvclo_squash && !probe_q_flush_req
                   && (probe_q_rptr_next == PTR_W'(probe_q_rptr + 4'd2)));
            cover (probe_bp_straddle_squash && !probe_q_flush_req
                   && (probe_q_rptr_next == PTR_W'(probe_q_rptr + 4'd3)));
            cover (exu2ifu_pc_new_req_i && probe_bp_steer_commit);
        end
    end
endmodule
