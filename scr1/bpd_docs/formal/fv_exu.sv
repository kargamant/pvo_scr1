// Formal harness for the real SCR1 EXU training path — BPU-FV-010
// (training only on retired control transfers; BHT/BTB/IBTB index/field
// invariants) plus the EXU side of BPU-FV-009 / BPU-F-016 / BPU-F-018 and
// trap/training interaction (BPU-F-019, EXU part).
//
// Real RTL instantiated:
//   - scr1_pipe_exu.sv (target config -DSCR1_CFG_RV32IMC_MAX; DBG/TDU enabled
//     in the target configuration but their inputs are held inactive here;
//     TDU/DGB logic is therefore present but in its idle state)
//   - scr1_pipe_idu.sv (combinational decoder feeding EXU, so the IDU->EXU
//     command legality is the real decoder's contract, not assumed)
//   - scr1_pipe_btb.sv  (P_SIZE=8, IDX_W=3) and scr1_pipe_ibtb.sv
//     (P_SIZE=8, IDX_W=3) driven by the real EXU training outputs, so the
//     stored entries/fields are observed end-to-end.
//   - scr1_pipe_ialu.sv / scr1_pipe_lsu.sv (EXU submodules)
//
// Config: default architecture include (BHT 1024 -> SCR1_BP_BHT_IDX_W=10,
// gshare off; BTB/IBTB instantiated small).  BHT is NOT instantiated inside
// this harness (1024 entries is impractical for BMC); the BHT training pulse,
// index (PC[10:1]) and taken value are proved at the EXU output boundary and
// the BHT table semantics are covered by the leaf harness fv_bht.sv.
//
// Representation-only prep (see rtl_prepare.py): BTB/IBTB unpacked arrays ->
// packed (for probes), and the dead helper include scr1_search_ms1.svh is
// syntax-rewritten for Yosys 0.71.  EXU/IDU/IALU/LSU logic is untouched.
//
// Assumptions (all listed in REPORT.md section "FV-010"):
//   A-exu-1 : initial reset only (past_valid==0 -> assume(!rst_n)).
//   A-exu-2 : debug/TDU inputs inactive (debug-only paths out of scope;
//             same scoping as A-env-4 on the IFU side).
//   A-exu-3 : carried IFU metadata coherent with the enqueued instruction:
//             at each enqueue that survives (exu_queue_en && !pc_new_req):
//               * ifu2exu_bp_index_i == enq_pc[10:1]  (gshare off; IFU
//                 ifu2exu_bp_index_o = ifu_head_pc[10:1]^gshare_hash)
//               * ifu2exu_bp_predicted_taken_i == (direct JAL/PC_IMM jump)
//                 for non-branch instructions (bpred predicts JAL taken,
//                 JALR not taken, non-branch 0)
//               * ifu2exu_bp_ras_vd_i only for a return-class indirect jump
//                 (rs1 in {x1,x5}, rd not in {x1,x5}); ibtb_vd only for a
//                 non-return indirect jump; they are mutually exclusive.
//   A-exu-4 : CSR contract: csr2exu_rw_exc_i only on a CSR access
//             (exu2csr_r_req_o | exu2csr_w_req_o), and csr2exu_new_pc_i[0]=0
//             (halfword-aligned trap/MRET PC, RVC).
//   A-exu-5 : no assumptions on IDU instruction bits, MPRF data, DMEM
//             handshakes/responses, IRQ/mstatus inputs, or branch direction.
//
// All assertions are BOUNDED (BMC depth set in run_exu_formal.sh); k-induction
// is attempted when WITH_IND=1 and reported separately.
`include "scr1_arch_description.svh"
`include "scr1_memif.svh"
`include "scr1_arch_types.svh"
`include "scr1_riscv_isa_decoding.svh"
`ifdef SCR1_TDU_EN
`include "scr1_tdu.svh"
`endif

module fv_exu;
    localparam int unsigned XLEN       = 32;
    localparam int unsigned BHT_IDX_W  = 10;   // target default BHT 1024
    localparam int unsigned BTB_P      = 8;
    localparam int unsigned BTB_IDX_W  = 3;
    localparam int unsigned BTB_TAG_W  = XLEN - (BTB_IDX_W + 2); // 27
    localparam int unsigned IBTB_P     = 8;
    localparam int unsigned IBTB_IDX_W = 3;
    localparam int unsigned IBTB_TAG_W = XLEN - (IBTB_IDX_W + 1); // 28

    // ------------------------------------------------------------------
    // Clock / reset and environment inputs
    // ------------------------------------------------------------------
    logic clk, rst_n;

    // IDU inputs (arbitrary instruction stream / decode inputs)
    logic [XLEN-1:0] ifu_instr;
    logic            ifu_vd, ifu_imem_err, ifu_err_rvi_hi;
    logic            idu_rdy_unused;

    // EXU IDU-side
    logic            idu_req;
    type_scr1_exu_cmd_s idu_cmd;
    logic            idu_use_rs1, idu_use_rs2, idu_use_rd, idu_use_imm;
    logic            exu_idu_rdy;

    // MPRF
    logic [`SCR1_MPRF_AWIDTH-1:0] exu_mprf_rs1_addr, exu_mprf_rs2_addr;
    logic [`SCR1_XLEN-1:0]        mprf_rs1_data, mprf_rs2_data;
    logic                         exu_mprf_w_req;
    logic [`SCR1_MPRF_AWIDTH-1:0] exu_mprf_rd_addr;
    logic [`SCR1_XLEN-1:0]        exu_mprf_rd_data;

    // CSR
    logic [SCR1_CSR_ADDR_WIDTH-1:0] exu_csr_rw_addr;
    logic                         exu_csr_r_req, exu_csr_w_req;
    logic [`SCR1_XLEN-1:0]        csr_r_data;
    type_scr1_csr_cmd_sel_e       exu_csr_w_cmd;
    logic [`SCR1_XLEN-1:0]        exu_csr_w_data;
    logic                         csr_rw_exc;
    logic                         exu_csr_take_irq, exu_csr_take_exc;
    logic                         exu_csr_mret_update, exu_csr_mret_instr;
    type_scr1_exc_code_e          exu_csr_exc_code;
    logic [`SCR1_XLEN-1:0]        exu_csr_trap_val;
    logic [`SCR1_XLEN-1:0]        csr_new_pc;
    logic                         csr_irq, csr_ip_ie, csr_mstatus_mie_up;

    // DMEM
    logic                         exu_dmem_req;
    type_scr1_mem_cmd_e           exu_dmem_cmd;
    type_scr1_mem_width_e         exu_dmem_width;
    logic [`SCR1_DMEM_AWIDTH-1:0] exu_dmem_addr;
    logic [`SCR1_DMEM_DWIDTH-1:0] exu_dmem_wdata;
    logic                         dmem_req_ack;
    logic [`SCR1_DMEM_DWIDTH-1:0] dmem_rdata;
    type_scr1_mem_resp_e          dmem_resp;

    // EXU control
    logic exu_exc_req_o, exu_brkpt_o, exu_init_pc_o, exu_wfi_run2halt_o;
    logic exu_instret_o, exu_instret_no_exc_o, exu_busy_o;

    // Debug / TDU (held inactive by A-exu-2)
    logic hdu_no_commit, hdu_irq_dsbl, hdu_pc_advmt_dsbl, hdu_sstep;
    logic hdu_pbuf_fetch, hdu_dbg_halted, hdu_dbg_run2halt, hdu_dbg_halt2run;
    logic hdu_dbg_run_start;
    logic [`SCR1_XLEN-1:0] hdu_dbg_new_pc;
    logic [SCR1_TDU_ALLTRIG_NUM-1:0] tdu_ibrkpt_match;
    logic tdu_ibrkpt_exc_req, tdu_lsu_ibrkpt_exc_req;
    logic [SCR1_TDU_MTRIG_NUM-1:0] tdu_lsu_dbrkpt_match;
    logic tdu_lsu_dbrkpt_exc_req;
    type_scr1_brkm_instr_mon_s exu_tdu_imon;
    type_scr1_brkm_lsu_mon_s   lsu_tdu_dmon;
    logic [SCR1_TDU_ALLTRIG_NUM-1:0] exu_tdu_ibrkpt_ret;
    logic exu_hdu_ibrkpt_hw;

    // PC interface
    logic [`SCR1_XLEN-1:0] exu_pc_curr, exu_csr_pc_next;
    logic                  exu_pc_new_req;
    logic [`SCR1_XLEN-1:0] exu_pc_new;

    // Predictor interfaces
    logic                      ifu_ras_vd;
    logic [`SCR1_XLEN-1:0]     ifu_ras_target;
    logic                      ifu_pred_taken;
    logic [BHT_IDX_W-1:0]      ifu_bp_index;
    logic                      exu_bht_upd_vd;
    logic [BHT_IDX_W-1:0]      exu_bht_upd_index;
    logic                      exu_bht_upd_taken;

    logic                      exu_btb_upd_vd;
    logic [`SCR1_XLEN-1:0]     exu_btb_upd_pc, exu_btb_upd_target;
    logic                      exu_btb_upd_safe, exu_btb_upd_is_cond, exu_btb_upd_rvclo;
    logic                      exu_fencei;          // D-02/OI-13 BTB invalidate request

    logic                      ifu_ibtb_vd;
    logic [`SCR1_XLEN-1:0]     ifu_ibtb_target;
    logic                      exu_ibtb_upd_vd;
    logic [`SCR1_XLEN-1:0]     exu_ibtb_upd_pc, exu_ibtb_upd_target;

    // BTB / IBTB instances (attached to EXU training outputs)
    logic            btb_hit, btb_safe, btb_is_cond, btb_rvclo;
    logic [XLEN-1:0] btb_target;
    logic [BHT_IDX_W-1:0] btb_bht_index;
    logic            ibtb_hit;
    logic [XLEN-1:0] ibtb_target;

    // ------------------------------------------------------------------
    // DUT instances
    // ------------------------------------------------------------------
    scr1_pipe_idu u_idu (
        .idu2ifu_rdy_o        (idu_rdy_unused),
        .ifu2idu_instr_i      (ifu_instr),
        .ifu2idu_imem_err_i   (ifu_imem_err),
        .ifu2idu_err_rvi_hi_i (ifu_err_rvi_hi),
        .ifu2idu_vd_i         (ifu_vd),
        .idu2exu_req_o        (idu_req),
        .idu2exu_cmd_o        (idu_cmd),
        .idu2exu_use_rs1_o    (idu_use_rs1),
        .idu2exu_use_rs2_o    (idu_use_rs2),
        .idu2exu_use_rd_o     (idu_use_rd),
        .idu2exu_use_imm_o    (idu_use_imm),
        .exu2idu_rdy_i        (exu_idu_rdy)
    );

    scr1_pipe_exu dut (
        .rst_n                        (rst_n),
        .clk                          (clk),
        .idu2exu_req_i                (idu_req),
        .exu2idu_rdy_o                (exu_idu_rdy),
        .idu2exu_cmd_i                (idu_cmd),
        .idu2exu_use_rs1_i            (idu_use_rs1),
        .idu2exu_use_rs2_i            (idu_use_rs2),
        .idu2exu_use_rd_i             (idu_use_rd),
        .idu2exu_use_imm_i            (idu_use_imm),
        .exu2mprf_rs1_addr_o          (exu_mprf_rs1_addr),
        .mprf2exu_rs1_data_i          (mprf_rs1_data),
        .exu2mprf_rs2_addr_o          (exu_mprf_rs2_addr),
        .mprf2exu_rs2_data_i          (mprf_rs2_data),
        .exu2mprf_w_req_o             (exu_mprf_w_req),
        .exu2mprf_rd_addr_o           (exu_mprf_rd_addr),
        .exu2mprf_rd_data_o           (exu_mprf_rd_data),
        .exu2csr_rw_addr_o            (exu_csr_rw_addr),
        .exu2csr_r_req_o              (exu_csr_r_req),
        .csr2exu_r_data_i             (csr_r_data),
        .exu2csr_w_req_o              (exu_csr_w_req),
        .exu2csr_w_cmd_o              (exu_csr_w_cmd),
        .exu2csr_w_data_o             (exu_csr_w_data),
        .csr2exu_rw_exc_i             (csr_rw_exc),
        .exu2csr_take_irq_o           (exu_csr_take_irq),
        .exu2csr_take_exc_o           (exu_csr_take_exc),
        .exu2csr_mret_update_o        (exu_csr_mret_update),
        .exu2csr_mret_instr_o         (exu_csr_mret_instr),
        .exu2csr_exc_code_o           (exu_csr_exc_code),
        .exu2csr_trap_val_o           (exu_csr_trap_val),
        .csr2exu_new_pc_i             (csr_new_pc),
        .csr2exu_irq_i                (csr_irq),
        .csr2exu_ip_ie_i              (csr_ip_ie),
        .csr2exu_mstatus_mie_up_i     (csr_mstatus_mie_up),
        .exu2dmem_req_o               (exu_dmem_req),
        .exu2dmem_cmd_o               (exu_dmem_cmd),
        .exu2dmem_width_o             (exu_dmem_width),
        .exu2dmem_addr_o              (exu_dmem_addr),
        .exu2dmem_wdata_o             (exu_dmem_wdata),
        .dmem2exu_req_ack_i           (dmem_req_ack),
        .dmem2exu_rdata_i             (dmem_rdata),
        .dmem2exu_resp_i              (dmem_resp),
        .exu2pipe_exc_req_o           (exu_exc_req_o),
        .exu2pipe_brkpt_o             (exu_brkpt_o),
        .exu2pipe_init_pc_o           (exu_init_pc_o),
        .exu2pipe_wfi_run2halt_o      (exu_wfi_run2halt_o),
        .exu2pipe_instret_o           (exu_instret_o),
        .exu2csr_instret_no_exc_o     (exu_instret_no_exc_o),
        .exu2pipe_exu_busy_o          (exu_busy_o),
        .hdu2exu_no_commit_i          (hdu_no_commit),
        .hdu2exu_irq_dsbl_i           (hdu_irq_dsbl),
        .hdu2exu_pc_advmt_dsbl_i      (hdu_pc_advmt_dsbl),
        .hdu2exu_dmode_sstep_en_i     (hdu_sstep),
        .hdu2exu_pbuf_fetch_i         (hdu_pbuf_fetch),
        .hdu2exu_dbg_halted_i         (hdu_dbg_halted),
        .hdu2exu_dbg_run2halt_i       (hdu_dbg_run2halt),
        .hdu2exu_dbg_halt2run_i       (hdu_dbg_halt2run),
        .hdu2exu_dbg_run_start_i      (hdu_dbg_run_start),
        .hdu2exu_dbg_new_pc_i         (hdu_dbg_new_pc),
        .exu2tdu_imon_o               (exu_tdu_imon),
        .tdu2exu_ibrkpt_match_i       (tdu_ibrkpt_match),
        .tdu2exu_ibrkpt_exc_req_i     (tdu_ibrkpt_exc_req),
        .lsu2tdu_dmon_o               (lsu_tdu_dmon),
        .tdu2lsu_ibrkpt_exc_req_i     (tdu_lsu_ibrkpt_exc_req),
        .tdu2lsu_dbrkpt_match_i       (tdu_lsu_dbrkpt_match),
        .tdu2lsu_dbrkpt_exc_req_i     (tdu_lsu_dbrkpt_exc_req),
        .exu2tdu_ibrkpt_ret_o         (exu_tdu_ibrkpt_ret),
        .exu2hdu_ibrkpt_hw_o          (exu_hdu_ibrkpt_hw),
        .exu2pipe_pc_curr_o           (exu_pc_curr),
        .exu2csr_pc_next_o            (exu_csr_pc_next),
        .exu2ifu_pc_new_req_o         (exu_pc_new_req),
        .exu2ifu_pc_new_o             (exu_pc_new),
        .ifu2exu_bp_ras_vd_i          (ifu_ras_vd),
        .ifu2exu_bp_ras_target_i      (ifu_ras_target),
        .ifu2exu_bp_predicted_taken_i (ifu_pred_taken),
        .ifu2exu_bp_index_i           (ifu_bp_index),
        .exu2ifu_bp_upd_vd_o          (exu_bht_upd_vd),
        .exu2ifu_bp_upd_index_o       (exu_bht_upd_index),
        .exu2ifu_bp_upd_taken_o       (exu_bht_upd_taken),
        .exu2ifu_bp_btb_upd_vd_o      (exu_btb_upd_vd),
        .exu2ifu_bp_btb_upd_pc_o      (exu_btb_upd_pc),
        .exu2ifu_bp_btb_upd_target_o  (exu_btb_upd_target),
        .exu2ifu_bp_btb_upd_safe_o    (exu_btb_upd_safe),
        .exu2ifu_bp_btb_upd_is_cond_o (exu_btb_upd_is_cond),
        .exu2ifu_bp_btb_upd_rvclo_o   (exu_btb_upd_rvclo),
        .exu2ifu_fencei_o             (exu_fencei),
        .ifu2exu_bp_ibtb_vd_i         (ifu_ibtb_vd),
        .ifu2exu_bp_ibtb_target_i     (ifu_ibtb_target),
        .exu2ifu_bp_ibtb_upd_vd_o     (exu_ibtb_upd_vd),
        .exu2ifu_bp_ibtb_upd_pc_o     (exu_ibtb_upd_pc),
        .exu2ifu_bp_ibtb_upd_target_o (exu_ibtb_upd_target)
    );

    scr1_pipe_btb #(
        .SCR1_BTB_SIZE  (BTB_P),
        .SCR1_BTB_IDX_W (BTB_IDX_W)
    ) u_btb (
        .clk               (clk),
        .rst_n             (rst_n),
        .btb_flush_i       (1'b0),   // D-02/OI-13 leaf state proof: flush behaviour is SMC-tested
        .btb_query_pc_i    (exu_pc_curr),
        .btb_hit_o         (btb_hit),
        .btb_target_o      (btb_target),
        .btb_safe_o        (btb_safe),
        .btb_is_cond_o     (btb_is_cond),
        .btb_rvclo_o       (btb_rvclo),
        .btb_bht_index_o   (btb_bht_index),
        .btb_upd_vd_i      (exu_btb_upd_vd),
        .btb_upd_pc_i      (exu_btb_upd_pc),
        .btb_upd_target_i  (exu_btb_upd_target),
        .btb_upd_safe_i    (exu_btb_upd_safe),
        .btb_upd_is_cond_i (exu_btb_upd_is_cond),
        .btb_upd_rvclo_i   (exu_btb_upd_rvclo)
    );

    scr1_pipe_ibtb #(
        .SCR1_IBTB_SIZE  (IBTB_P),
        .SCR1_IBTB_IDX_W (IBTB_IDX_W)
    ) u_ibtb (
        .clk               (clk),
        .rst_n             (rst_n),
        .ibtb_query_pc_i   (exu_pc_curr),
        .ibtb_hit_o        (ibtb_hit),
        .ibtb_target_o     (ibtb_target),
        .ibtb_upd_vd_i     (exu_ibtb_upd_vd),
        .ibtb_upd_pc_i     (exu_ibtb_upd_pc),
        .ibtb_upd_target_i (exu_ibtb_upd_target)
    );

    // ------------------------------------------------------------------
    // Observation probes (connected to dut.<signal> / u_btb.* / u_ibtb.*
    // after flatten by run_exu_formal.sh)
    // ------------------------------------------------------------------
    type_scr1_exu_cmd_s      probe_queue;
    logic                    probe_queue_vd;
    logic                    probe_exu_rdy;
    logic                    probe_exu_exc_req;
    logic [XLEN-1:0]         probe_pc_curr_ff;
    logic [BHT_IDX_W-1:0]    probe_bp_index_ff;
    logic                    probe_ialu_cmp;
    logic                    probe_branch_taken;
    logic                    probe_jb_taken;
    logic [XLEN-1:0]         probe_jb_new_pc;
    logic                    probe_bp_mispredict;
    logic                    probe_bp_dir_pred;
    logic                    probe_ras_hit;
    logic                    probe_ibtb_hit;
    logic                    probe_bp_recover_seq;
    logic                    probe_pc_curr_transfer;
    logic [XLEN-1:0]         probe_pc_curr_next;
    logic [XLEN-1:0]         probe_inc_pc;
    logic                    probe_init_pc;
    logic                    probe_exu_queue_en;
    logic                    probe_exu_queue_vd_next;
    logic                    probe_exu_bp_ras_vd;
    logic [XLEN-1:0]         probe_exu_bp_ras_target;
    logic                    probe_exu_bp_ibtb_vd;
    logic [XLEN-1:0]         probe_exu_bp_ibtb_target;
    logic                    probe_exu_bp_predicted_taken;
    logic                    probe_lsu_exc_req;
    logic                    probe_lsu_busy;
    logic                    probe_wfi_run_start_ff;
    logic [BTB_P-1:0]                    probe_btb_valid_q;
    logic [BTB_P-1:0][BTB_TAG_W-1:0]     probe_btb_tag_q;
    logic [BTB_P-1:0][XLEN-1:0]          probe_btb_target_q;
    logic [BTB_P-1:0]                    probe_btb_safe_q;
    logic [BTB_P-1:0]                    probe_btb_is_cond_q;
    logic [BTB_P-1:0]                    probe_btb_rvclo_q;
    logic [BTB_P-1:0][BHT_IDX_W-1:0]     probe_btb_bht_index_q;
    logic [IBTB_P-1:0]                   probe_ibtb_valid_q;
    logic [IBTB_P-1:0][IBTB_TAG_W-1:0]   probe_ibtb_tag_q;
    logic [IBTB_P-1:0][XLEN-1:0]         probe_ibtb_target_q;

    // ------------------------------------------------------------------
    // Reset history + assumptions
    // ------------------------------------------------------------------
    logic past_valid;
    initial past_valid = 1'b0;
    always @(posedge clk) past_valid <= 1'b1;
    always @(*) if (!past_valid) assume(!rst_n);

    logic rst_d;
    always @(posedge clk) rst_d <= !rst_n;

    // A-exu-2: debug / TDU inputs inactive (idle debug subsystem).
    always @(*) begin
        if (past_valid && rst_n) begin
            assume (!hdu_no_commit);
            assume (!hdu_irq_dsbl);
            assume (!hdu_pc_advmt_dsbl);
            assume (!hdu_sstep);
            assume (!hdu_pbuf_fetch);
            assume (!hdu_dbg_halted);
            assume (!hdu_dbg_run2halt);
            assume (!hdu_dbg_halt2run);
            assume (!hdu_dbg_run_start);
            assume (tdu_ibrkpt_match == '0);
            assume (!tdu_ibrkpt_exc_req);
            assume (!tdu_lsu_ibrkpt_exc_req);
            assume (tdu_lsu_dbrkpt_match == '0);
            assume (!tdu_lsu_dbrkpt_exc_req);
        end
    end

    // A-exu-4: CSR access exception only for a CSR access; aligned new PC.
    always @(*) begin
        if (past_valid && rst_n) begin
            assume (!csr_rw_exc || exu_csr_r_req || exu_csr_w_req);
            assume (!csr_new_pc[0]);
        end
    end

    // A-exu-5: DMEM protocol contract (analogous to IFU A-env-2): a memory
    // response (OK/ERR) is only returned while a transaction is outstanding
    // (LSU FSM BUSY).  Without this an unconstrained memory could return
    // RDY_ER with no LSU request and raise a spurious lsu_exc_req on any
    // instruction (including branches/jumps -> spurious exu_exc_req).
    always @(*) begin
        if (past_valid && rst_n) begin
            assume ((dmem_resp == SCR1_MEM_RESP_NOTRDY) || probe_lsu_busy);
        end
    end

    // A-exu-3: carried IFU metadata coherence at a surviving enqueue.
    wire capture_new = probe_exu_queue_en && !exu_pc_new_req;
    wire [XLEN-1:0] enq_pc = probe_queue_vd ? probe_pc_curr_next : probe_pc_curr_ff;
    // Return classification in IDU-command terms (matches IFU ras_is_return,
    // scr1_pipe_ifu.sv:1287-1291).  RVI jalr: rs1 in {x1,x5}, rd not in
    // {x1,x5}.  RVC c.jr: rs1 field in {x1,x5}; c.jalr is a call (rd_wb_sel =
    // INC_PC, rd=x1) and is not a return.  NOTE: for c.jr the EXU queue's
    // rd_addr field is stale (IDU does not set use_rd), so rd_addr must not
    // be used in the RVC class test.
    wire cmd_rs1_link = (idu_cmd.rs1_addr == 5'd1) || (idu_cmd.rs1_addr == 5'd5);
    wire cmd_rd_link  = (idu_cmd.rd_addr  == 5'd1) || (idu_cmd.rd_addr  == 5'd5);
    wire cmd_is_ret = idu_cmd.jump_req && (idu_cmd.sum2_op == SCR1_SUM2_OP_REG_IMM)
                      && (idu_cmd.instr_rvc
                          ? (cmd_rs1_link && (idu_cmd.rd_wb_sel != SCR1_RD_WB_INC_PC))
                          : (cmd_rs1_link && !cmd_rd_link));
    always @(*) begin
        if (past_valid && rst_n && capture_new) begin
            assume (ifu_bp_index == enq_pc[BHT_IDX_W:1]);
            // bpred direction: JAL/PC_IMM jump predicted taken; JALR/indirect
            // and non-control predicted not-taken; conditional branches free.
            assume (idu_cmd.jump_req ? (ifu_pred_taken == (idu_cmd.sum2_op == SCR1_SUM2_OP_PC_IMM))
                                     : (ifu_pred_taken == 1'b0));
            assume (!ifu_ras_vd || cmd_is_ret);
            assume (!ifu_ibtb_vd || (idu_cmd.jump_req && (idu_cmd.sum2_op == SCR1_SUM2_OP_REG_IMM)
                                     && !cmd_is_ret));
            assume (!(ifu_ras_vd && ifu_ibtb_vd));
        end
    end

    // ------------------------------------------------------------------
    // Independent reference expressions for resolution / mispredict / redirect
    // ------------------------------------------------------------------
    wire [XLEN-1:0] q_imm    = probe_queue.imm;
    wire            q_branch = probe_queue.branch_req;
    wire            q_jump   = probe_queue.jump_req;
    wire            q_rvc    = probe_queue.instr_rvc;
    wire            q_pc_imm = (probe_queue.sum2_op == SCR1_SUM2_OP_PC_IMM);

    // Independent IALU comparison model for the branch condition.
    wire ialu_vd_ref = probe_queue_vd && (probe_queue.ialu_cmd != SCR1_IALU_CMD_NONE);
    wire [XLEN-1:0] op1_ref = ialu_vd_ref ? mprf_rs1_data : 32'd0;
    wire [XLEN-1:0] op2_ref = ialu_vd_ref ? ((probe_queue.ialu_op == SCR1_IALU_OP_REG_REG)
                                             ? mprf_rs2_data : q_imm) : 32'd0;
    wire signed [XLEN-1:0] op1_s = op1_ref;
    wire signed [XLEN-1:0] op2_s = op2_ref;
    logic cmp_ref;
    always @(*) begin
        case (probe_queue.ialu_cmd)
            SCR1_IALU_CMD_SUB_LT : cmp_ref = (op1_s <  op2_s);
            SCR1_IALU_CMD_SUB_LTU: cmp_ref = (op1_ref <  op2_ref);
            SCR1_IALU_CMD_SUB_EQ : cmp_ref = (op1_ref == op2_ref);
            SCR1_IALU_CMD_SUB_NE : cmp_ref = (op1_ref != op2_ref);
            SCR1_IALU_CMD_SUB_GE : cmp_ref = (op1_s >= op2_s);
            SCR1_IALU_CMD_SUB_GEU: cmp_ref = (op1_ref >= op2_ref);
            default              : cmp_ref = 1'b0;
        endcase
    end

    wire branch_taken_ref = q_branch && cmp_ref;
    wire jb_taken_ref     = q_jump || branch_taken_ref;
    wire [XLEN-1:0] sum2_addr_ref = (probe_queue.sum2_op == SCR1_SUM2_OP_REG_IMM)
                                  ? (mprf_rs1_data + q_imm)
                                  : (probe_pc_curr_ff + q_imm);
    wire [XLEN-1:0] jb_new_pc_ref = sum2_addr_ref & 32'hFFFF_FFFE;
    wire [XLEN-1:0] inc_pc_ref    = probe_pc_curr_ff + (q_rvc ? 32'd2 : 32'd4);

    wire retire = exu_instret_o;
    wire [31:0] pc = probe_pc_curr_ff;

    wire ras_hit_ref  = probe_exu_bp_ras_vd  && (jb_new_pc_ref == probe_exu_bp_ras_target);
    wire ibtb_hit_ref = probe_exu_bp_ibtb_vd && (jb_new_pc_ref == probe_exu_bp_ibtb_target);
    wire mispredict_ref = (jb_taken_ref ^ probe_exu_bp_predicted_taken)
                          && !ras_hit_ref && !ibtb_hit_ref;

    wire q_rs1_link = (probe_queue.rs1_addr == 5'd1) || (probe_queue.rs1_addr == 5'd5);
    wire q_rd_link  = (probe_queue.rd_addr  == 5'd1) || (probe_queue.rd_addr  == 5'd5);
    wire is_ret_cmd = q_jump && (probe_queue.sum2_op == SCR1_SUM2_OP_REG_IMM)
                      && (q_rvc
                          ? (q_rs1_link && (probe_queue.rd_wb_sel != SCR1_RD_WB_INC_PC))
                          : (q_rs1_link && !q_rd_link));
    wire is_direct_jump   = q_jump && q_pc_imm;
    wire is_indirect_jump = q_jump && (probe_queue.sum2_op == SCR1_SUM2_OP_REG_IMM);
    wire is_ind_nonret    = is_indirect_jump && !is_ret_cmd;

    // FV-016: resolved direct jump/branch target = PC + imm, masked to
    // halfword alignment (RTL SCR1_JUMP_MASK = 32'hFFFF_FFFE).  Independent of
    // the RTL sum2/ialu path (uses the instruction PC and immediate directly).
    wire [XLEN-1:0] direct_target_ref = (probe_pc_curr_ff + q_imm) & 32'hFFFF_FFFE;
    // Valid queue entries only (queue payload is stale when !queue_vd).
    wire direct_jump_vd   = probe_queue_vd && is_direct_jump;
    wire branch_taken_vd  = probe_queue_vd && q_branch && branch_taken_ref;
    // Direct taken control transfers: direct jump or taken conditional branch.
    // These are exactly the instructions for which BTB training stores a
    // resolved PC+imm target and for which the EXU has no BTB target input.
    wire direct_taken_vd  = direct_jump_vd || branch_taken_vd;

    // Training reference expressions.
    wire bht_train_ref  = q_branch;
    wire btb_train_ref  = branch_taken_ref || is_direct_jump;
    wire ibtb_train_ref = is_indirect_jump;

    // Redirect sources / priority (debug off).
    wire take_mret = exu_csr_mret_instr && !csr_mstatus_mie_up;
    wire redirect_take_any = exu_csr_take_irq || exu_csr_take_exc || exu_csr_mret_instr;
    wire redirect_wfi = probe_wfi_run_start_ff;
    wire redirect_fencei = probe_queue_vd && probe_queue.fencei_req;
    wire redirect_mispred = probe_queue_vd && mispredict_ref;

    // ------------------------------------------------------------------
    // Previous-cycle captures for temporal properties
    // ------------------------------------------------------------------
    logic                      prev_rst_n;
    logic                      prev_btb_upd, prev_ibtb_upd;
    logic [XLEN-1:0]           prev_btb_pc, prev_btb_target, prev_ibtb_pc, prev_ibtb_target;
    logic                      prev_btb_safe, prev_btb_cond, prev_btb_rvclo;
    logic [XLEN-1:0]           prev_jb_new_pc;   // FV-016: resolved target at training
    logic [BTB_P-1:0]          prev_btb_valid;
    logic [BTB_P-1:0][BTB_TAG_W-1:0]  prev_btb_tag;
    logic [BTB_P-1:0][XLEN-1:0]       prev_btb_target_q;
    logic [BTB_P-1:0]          prev_btb_safe_q, prev_btb_cond_q, prev_btb_rvclo_q;
    logic [BTB_P-1:0][BHT_IDX_W-1:0]  prev_btb_bht_q;
    logic [IBTB_P-1:0]         prev_ibtb_valid;
    logic [IBTB_P-1:0][IBTB_TAG_W-1:0] prev_ibtb_tag;
    logic [IBTB_P-1:0][XLEN-1:0]       prev_ibtb_target_q;

    always @(posedge clk) begin
        prev_rst_n      <= rst_n;
        prev_btb_upd    <= exu_btb_upd_vd;
        prev_btb_pc     <= exu_btb_upd_pc;
        prev_btb_target <= exu_btb_upd_target;
        prev_btb_safe   <= exu_btb_upd_safe;
        prev_btb_cond   <= exu_btb_upd_is_cond;
        prev_btb_rvclo  <= exu_btb_upd_rvclo;
        prev_jb_new_pc  <= jb_new_pc_ref;
        prev_btb_valid  <= probe_btb_valid_q;
        prev_btb_tag    <= probe_btb_tag_q;
        prev_btb_target_q <= probe_btb_target_q;
        prev_btb_safe_q <= probe_btb_safe_q;
        prev_btb_cond_q <= probe_btb_is_cond_q;
        prev_btb_rvclo_q <= probe_btb_rvclo_q;
        prev_btb_bht_q  <= probe_btb_bht_index_q;
        prev_ibtb_upd   <= exu_ibtb_upd_vd;
        prev_ibtb_pc    <= exu_ibtb_upd_pc;
        prev_ibtb_target <= exu_ibtb_upd_target;
        prev_ibtb_valid <= probe_ibtb_valid_q;
        prev_ibtb_tag   <= probe_ibtb_tag_q;
        prev_ibtb_target_q <= probe_ibtb_target_q;
    end

    // Independent expected BTB/IBTB next state from the previous-cycle state
    // and the captured training event (single write port; no write otherwise).
    wire [BTB_IDX_W-1:0]  prev_btb_idx  = prev_btb_pc[BTB_IDX_W+1:2];
    wire [BTB_TAG_W-1:0]  prev_btb_tagw = prev_btb_pc[XLEN-1:BTB_IDX_W+2];
    wire [IBTB_IDX_W-1:0] prev_ibtb_idx = prev_ibtb_pc[IBTB_IDX_W:1];
    wire [IBTB_TAG_W-1:0] prev_ibtb_tagw = prev_ibtb_pc[XLEN-1:IBTB_IDX_W+1];

    logic [BTB_P-1:0]                 exp_btb_valid;
    logic [BTB_P-1:0][BTB_TAG_W-1:0]  exp_btb_tag;
    logic [BTB_P-1:0][XLEN-1:0]       exp_btb_target_q;
    logic [BTB_P-1:0]                 exp_btb_safe_q, exp_btb_cond_q, exp_btb_rvclo_q;
    logic [BTB_P-1:0][BHT_IDX_W-1:0]  exp_btb_bht_q;
    logic [IBTB_P-1:0]                exp_ibtb_valid;
    logic [IBTB_P-1:0][IBTB_TAG_W-1:0] exp_ibtb_tag;
    logic [IBTB_P-1:0][XLEN-1:0]      exp_ibtb_target_q;

    always @(*) begin
        exp_btb_valid = prev_btb_valid;
        exp_btb_tag = prev_btb_tag;
        exp_btb_target_q = prev_btb_target_q;
        exp_btb_safe_q = prev_btb_safe_q;
        exp_btb_cond_q = prev_btb_cond_q;
        exp_btb_rvclo_q = prev_btb_rvclo_q;
        exp_btb_bht_q = prev_btb_bht_q;
        if (prev_btb_upd) begin
            exp_btb_valid[prev_btb_idx] = 1'b1;
            exp_btb_tag[prev_btb_idx] = prev_btb_tagw;
            exp_btb_target_q[prev_btb_idx] = prev_btb_target;
            exp_btb_safe_q[prev_btb_idx] = prev_btb_safe;
            exp_btb_cond_q[prev_btb_idx] = prev_btb_cond;
            exp_btb_rvclo_q[prev_btb_idx] = prev_btb_rvclo;
            exp_btb_bht_q[prev_btb_idx] = prev_btb_pc[BHT_IDX_W:1];
        end
        exp_ibtb_valid = prev_ibtb_valid;
        exp_ibtb_tag = prev_ibtb_tag;
        exp_ibtb_target_q = prev_ibtb_target_q;
        if (prev_ibtb_upd) begin
            exp_ibtb_valid[prev_ibtb_idx] = 1'b1;
            exp_ibtb_tag[prev_ibtb_idx] = prev_ibtb_tagw;
            exp_ibtb_target_q[prev_ibtb_idx] = prev_ibtb_target;
        end
    end

    // ------------------------------------------------------------------
    // Assertions: basic EXU resolution and retirements
    // ------------------------------------------------------------------
    always @(posedge clk) begin
        if (past_valid && rst_n) begin
            // EXU status / retirement definitions
            assert (exu_instret_o == (probe_queue_vd && probe_exu_rdy));
            assert (exu_busy_o == (probe_queue_vd && !probe_exu_rdy));
            assert (exu_csr_take_exc == probe_exu_exc_req);
            assert (probe_exu_exc_req == (probe_queue_vd && (probe_queue.exc_req || probe_lsu_exc_req || csr_rw_exc)));

            // Relative constants used by the mux / PC checks (target config).
            assert (exu_pc_curr == probe_pc_curr_ff);
            assert (!probe_pc_curr_ff[0]);
            assert (!exu_pc_new[0]);

            // Resolution reference: branch condition, jb_taken, target, PC+size
            assert (probe_branch_taken == branch_taken_ref);
            assert (probe_jb_taken == jb_taken_ref);
            assert (probe_jb_new_pc == jb_new_pc_ref);
            assert (probe_inc_pc == inc_pc_ref);

            // Independent comparison model agrees with the IALU output.
            assert (probe_ialu_cmp == cmp_ref);

            // Mispredict classification (local formulas, independent refs)
            assert (probe_bp_dir_pred == probe_exu_bp_predicted_taken);
            assert (probe_ras_hit == ras_hit_ref);
            assert (probe_ibtb_hit == ibtb_hit_ref);
            assert (probe_bp_mispredict == mispredict_ref);
            assert (probe_bp_recover_seq == (probe_queue_vd && mispredict_ref && !jb_taken_ref));

            // Correct-target mask rules: a target match on RAS or IBTB always
            // suppresses the mispredict (direction or target).
            assert (!(ras_hit_ref || ibtb_hit_ref) || !mispredict_ref);

            // IDU command legality as seen at the EXU queue (real IDU decoder).
            if (probe_queue_vd) begin
                assert (!(probe_queue.jump_req && probe_queue.branch_req));
                assert (!(probe_queue.branch_req && probe_queue.exc_req));
                assert (!(probe_queue.jump_req && probe_queue.exc_req));
                assert (!(probe_queue.branch_req && (probe_queue.lsu_cmd != SCR1_LSU_CMD_NONE)));
            end
        end
    end

    // ------------------------------------------------------------------
    // Assertions: BPU-FV-010 training legality and invariants
    // ------------------------------------------------------------------
    always @(posedge clk) begin
        if (past_valid && rst_n) begin
            // --- BHT training channel (conditional branches only) ---
            assert (exu_bht_upd_vd == (retire && q_branch));
            assert (exu_bht_upd_vd == (probe_queue_vd && probe_exu_rdy && q_branch));
            assert (exu_bht_upd_index == probe_bp_index_ff);
            assert (exu_bht_upd_taken == branch_taken_ref);
            // index invariant: carried fetch index equals PC[10:1] (gshare off)
            if (probe_queue_vd)
                assert (probe_bp_index_ff == pc[BHT_IDX_W:1]);
            if (exu_bht_upd_vd)
                assert (exu_bht_upd_index == pc[BHT_IDX_W:1]);
            // no training from traps/exceptions, non-retired, non-control
            assert (!exu_bht_upd_vd || !probe_exu_exc_req);
            assert (!exu_bht_upd_vd || !exu_csr_take_exc);
            assert (!exu_bht_upd_vd || probe_queue_vd);
            assert (!exu_bht_upd_vd || q_branch);
            assert (!exu_bht_upd_vd || retire);

            // --- BTB training channel: retired taken direct branch/jump ---
            assert (exu_btb_upd_vd == (retire && btb_train_ref));
            assert (!exu_btb_upd_vd || !probe_exu_exc_req);
            assert (!exu_btb_upd_vd || !exu_csr_take_exc);
            assert (!exu_btb_upd_vd || probe_queue_vd);
            assert (!exu_btb_upd_vd || (q_branch || is_direct_jump));
            assert (!exu_btb_upd_vd || (q_branch ? branch_taken_ref : 1'b1));
            // no BTB allocation on indirect/return, not-taken, traps, non-retired
            assert (!(exu_btb_upd_vd && is_indirect_jump));
            assert (!(exu_btb_upd_vd && q_branch && !branch_taken_ref));
            // fields of the BTB training event
            assert (exu_btb_upd_pc == probe_pc_curr_ff);
            assert (exu_btb_upd_target == jb_new_pc_ref);
            assert (exu_btb_upd_safe == ~(probe_pc_curr_ff[1] ^ q_rvc));
            assert (exu_btb_upd_is_cond == q_branch);
            assert (exu_btb_upd_rvclo == (q_rvc && !probe_pc_curr_ff[1]));
            assert (!(exu_btb_upd_safe && exu_btb_upd_rvclo));
            if (exu_btb_upd_vd)
                assert (!exu_btb_upd_target[0]);

            // --- FV-016: target coherence of direct jump/branch BTB training ---
            // The target stored on a BTB update is the architecturally resolved
            // target jb_new_pc = PC + imm & SCR1_JUMP_MASK.  For direct jumps and
            // conditional branches this is exactly the predictor target that
            // IFU steered to (same PC+imm), so coherent training keeps the BTB
            // entry's target equal to the real target of that instruction.
            // This is asserted against the probe of jb_new_pc and against an
            // independent PC+imm expression (no BTB target is carried to EXU).
            if (exu_btb_upd_vd) begin
                assert (exu_btb_upd_target == probe_jb_new_pc);
                assert (exu_btb_upd_target == jb_new_pc_ref);
            end
            // Direct jump: always trains on retirement, target = PC+imm.
            if (direct_jump_vd) begin
                assert (exu_btb_upd_vd == retire);
                if (retire) begin
                    assert (exu_btb_upd_target == direct_target_ref);
                    assert (exu_btb_upd_target == probe_jb_new_pc);
                end
            end
            // Taken conditional branch: same PCIMM target formula.
            if (branch_taken_vd) begin
                assert (exu_btb_upd_vd == retire);
                if (retire)
                    assert (exu_btb_upd_target == direct_target_ref);
            end

            // --- IBTB training channel: retired indirect jump (REG_IMM).
            // NOTE: RTL scr1_pipe_exu.sv:949-954 trains IBTB on *all* retired
            // indirect jumps (jalr / c.jr / c.jalr), including returns; RAS
            // prediction priority means returns never read IBTB.  This matches
            // the RTL and is stated in the plan as "resolved indirect jump";
            // returns are covered explicitly below. ---
            assert (exu_ibtb_upd_vd == (retire && ibtb_train_ref));
            assert (!exu_ibtb_upd_vd || !probe_exu_exc_req);
            assert (!exu_ibtb_upd_vd || !exu_csr_take_exc);
            assert (!exu_ibtb_upd_vd || probe_queue_vd);
            assert (!exu_ibtb_upd_vd || q_jump);
            assert (!exu_ibtb_upd_vd || (probe_queue.sum2_op == SCR1_SUM2_OP_REG_IMM));
            // no IBTB training for direct jumps / branches / traps / non-retired
            assert (!(exu_ibtb_upd_vd && is_direct_jump));
            assert (!(exu_ibtb_upd_vd && q_branch));
            assert (exu_ibtb_upd_pc == probe_pc_curr_ff);
            assert (exu_ibtb_upd_target == jb_new_pc_ref);
            if (exu_ibtb_upd_vd)
                assert (!exu_ibtb_upd_target[0]);
        end
    end

    // ------------------------------------------------------------------
    // Assertions: stored predictor entries and no-write-otherwise
    // ------------------------------------------------------------------
    always @(posedge clk) begin
        if (past_valid && rst_n && prev_rst_n) begin
            // BTB stored state (P_SIZE=8): exact one-write semantics, fields,
            // bht_index stored = PC[10:1] (literal default BHT index width).
            assert (probe_btb_valid_q == exp_btb_valid);
            assert (probe_btb_tag_q == exp_btb_tag);
            assert (probe_btb_target_q == exp_btb_target_q);
            assert (probe_btb_safe_q == exp_btb_safe_q);
            assert (probe_btb_is_cond_q == exp_btb_cond_q);
            assert (probe_btb_rvclo_q == exp_btb_rvclo_q);
            assert (probe_btb_bht_index_q == exp_btb_bht_q);
            if (prev_btb_upd) begin
                assert (probe_btb_valid_q[prev_btb_idx] == 1'b1);
                assert (probe_btb_tag_q[prev_btb_idx] == prev_btb_pc[XLEN-1:BTB_IDX_W+2]);
                assert (probe_btb_target_q[prev_btb_idx] == prev_btb_target);
                // FV-016: the stored target equals the resolved target of the
                // retired direct jump/branch that trained it (coherent learning).
                assert (probe_btb_target_q[prev_btb_idx] == prev_jb_new_pc);
                assert (probe_btb_safe_q[prev_btb_idx] == prev_btb_safe);
                assert (probe_btb_is_cond_q[prev_btb_idx] == prev_btb_cond);
                assert (probe_btb_rvclo_q[prev_btb_idx] == prev_btb_rvclo);
                assert (probe_btb_bht_index_q[prev_btb_idx] == prev_btb_pc[BHT_IDX_W:1]);
            end

            // IBTB stored state (P_SIZE=8 -> idx=PC[3:1], tag=PC[31:4]).
            assert (probe_ibtb_valid_q == exp_ibtb_valid);
            assert (probe_ibtb_tag_q == exp_ibtb_tag);
            assert (probe_ibtb_target_q == exp_ibtb_target_q);
            if (prev_ibtb_upd) begin
                assert (probe_ibtb_valid_q[prev_ibtb_idx] == 1'b1);
                assert (probe_ibtb_tag_q[prev_ibtb_idx] == prev_ibtb_pc[XLEN-1:IBTB_IDX_W+1]);
                assert (probe_ibtb_target_q[prev_ibtb_idx] == prev_ibtb_target);
            end
        end
    end

    // ------------------------------------------------------------------
    // Assertions: EXU mispredict semantics (FV-016 EXU part), redirect
    // priority and target (FV-009 EXU side), recovery (F-018 EXU part)
    // ------------------------------------------------------------------
    always @(posedge clk) begin
        if (past_valid && rst_n) begin
            // Redirect request is the exact OR of all sources (debug off).
            assert (exu_pc_new_req == (probe_init_pc
                    || exu_csr_take_irq || exu_csr_take_exc
                    || take_mret || redirect_fencei || redirect_wfi
                    || redirect_mispred));

            // A resolved EXU mispredict always raises a new-PC request in the
            // same cycle (EXU side of FV-009: never dropped / never delayed).
            assert (!redirect_mispred || exu_pc_new_req);
            // Exception / IRQ / MRET / FENCE.I / WFI-start also always redirect.
            assert (!exu_csr_take_exc || exu_pc_new_req);
            assert (!exu_csr_take_irq || exu_pc_new_req);
            assert (!(exu_csr_mret_instr && !csr_mstatus_mie_up) || exu_pc_new_req);
            assert (!redirect_fencei || exu_pc_new_req);
            // D-02/OI-13: the BTB invalidate request is exactly the FENCE.I retire
            // event that raises the FENCE.I redirect in the same cycle.
            assert (exu_fencei == (probe_queue_vd && probe_queue.fencei_req));
            assert (!redirect_wfi || exu_pc_new_req);

            // Redirect target mux priority, mirroring scr1_pipe_exu.sv:
            // init > {trap, irq, mret} > wfi_run_start > fencei >
            // bp_recover_seq (mispredict not-taken) > default (jb_new_pc).
            // Debug run-start is excluded by A-exu-2.
            if (probe_init_pc) begin
                assert (exu_pc_new == SCR1_RST_VECTOR);
            end else if (exu_csr_take_exc || exu_csr_take_irq || exu_csr_mret_instr) begin
                assert (exu_pc_new == csr_new_pc);
            end else if (redirect_wfi) begin
                assert (exu_pc_new == probe_pc_curr_ff);
            end else if (probe_queue.fencei_req) begin
                assert (exu_pc_new == inc_pc_ref);
            end else if (probe_bp_recover_seq) begin
                assert (exu_pc_new == inc_pc_ref);
            end else begin
                assert (exu_pc_new == jb_new_pc_ref);
            end

            // F-018: when a resolved mispredict is the winning redirect source,
            // not-taken recovery uses the RVC-aware sequential PC and taken
            // recovery uses the resolved (even) target.
            if (redirect_mispred) begin
                assert (exu_pc_new_req);
                // The target below applies only when mispredict wins the mux;
                // a simultaneous trap/irq/mret/wfi/fencei has higher priority
                // (covered by the mux assertions above).
                if (!(probe_init_pc || exu_csr_take_exc || exu_csr_take_irq
                      || exu_csr_mret_instr || redirect_wfi || probe_queue.fencei_req))
                    assert (exu_pc_new == (jb_taken_ref ? jb_new_pc_ref : inc_pc_ref));
            end

            // Mispredict semantics by transfer class (under A-exu-3
            // carried-metadata coherence).
            if (probe_queue_vd) begin
                if (q_branch) begin
                    // conditional branch: direction-only mispredict
                    assert (!probe_exu_bp_ras_vd && !probe_exu_bp_ibtb_vd);
                    assert (probe_bp_mispredict == (branch_taken_ref ^ probe_exu_bp_predicted_taken));
                end else if (is_direct_jump) begin
                    // direct JAL/c.jal: predicted taken; no target comparison
                    // is carried on the EXU side (BTB target coherence is
                    // established by BTB training, FV-010).
                    assert (probe_exu_bp_predicted_taken);
                    assert (!probe_exu_bp_ras_vd && !probe_exu_bp_ibtb_vd);
                    assert (!probe_bp_mispredict);
                end else if (is_ind_nonret) begin
                    // non-return indirect jump: predicted taken only via IBTB;
                    // target match masks the mispredict, mismatch/absence
                    // raises it.
                    assert (!probe_exu_bp_predicted_taken);
                    assert (!probe_exu_bp_ras_vd);
                    assert (probe_bp_mispredict == !(probe_exu_bp_ibtb_vd && ibtb_hit_ref));
                    if (probe_exu_bp_ibtb_vd)
                        assert (probe_bp_mispredict == !ibtb_hit_ref);
                end else if (is_ret_cmd) begin
                    // return: predicted only via RAS; target match masks.
                    assert (!probe_exu_bp_predicted_taken);
                    assert (!probe_exu_bp_ibtb_vd);
                    if (probe_exu_bp_ras_vd)
                        assert (probe_bp_mispredict == !ras_hit_ref);
                    else
                        assert (probe_bp_mispredict);
                end else if (!q_jump) begin
                    // non-control instruction: no mispredict/training
                    assert (!probe_exu_bp_predicted_taken);
                    assert (!probe_exu_bp_ras_vd && !probe_exu_bp_ibtb_vd);
                    assert (!probe_bp_mispredict);
                end
            end

            // -----------------------------------------------------------------
            // FV-016: direct jump/branch target coherence and the direct-BTB
            // target-mismatch limitation (BPU-A-025 / F-016).
            // -----------------------------------------------------------------
            // Coherent BTB hit for a direct taken transfer: the BTB target
            // equals the resolved target.  For a direct jump the carried
            // prediction is taken (A-exu-3), so bp_mispredict == 0 and no
            // redirect is raised.  For a taken conditional branch the BTB target
            // matching does not remove a direction error: mispredict is
            // direction-only (predicted not-taken) as usual.
            if (direct_taken_vd && btb_hit && (btb_target == jb_new_pc_ref)) begin
                assert (probe_jb_taken);
                if (is_direct_jump) begin
                    assert (!probe_bp_mispredict);
                    assert (!redirect_mispred);
                end else begin
                    assert (probe_bp_mispredict == !probe_exu_bp_predicted_taken);
                end
            end
            // Design limitation: EXU carries no BTB target and compares none for
            // direct jumps / conditional branches.  If a BTB hit's target
            // disagrees with the resolved target (corrupt / stale / self-modified
            // entry), there is still no target-mismatch detection:
            //   * direct jump: direction is correctly taken -> mispredict stays 0;
            //   * taken conditional branch: mispredict is exactly the direction
            //     error (!predicted_taken), independent of the BTB target.
            // This documents the baseline behaviour (waiver candidate BPU-A-025 /
            // F-016); detection relies on coherent training above.
            if (direct_taken_vd && btb_hit && (btb_target != jb_new_pc_ref)) begin
                if (is_direct_jump) begin
                    assert (!probe_bp_mispredict);
                    assert (!redirect_mispred);
                end else begin
                    assert (probe_bp_mispredict == !probe_exu_bp_predicted_taken);
                end
            end
            // Direct taken jump: direction mismatch is the only mispredict
            // source; with carried predicted_taken (A-exu-3) it is always 0.
            if (direct_jump_vd) begin
                assert (probe_jb_taken);
                assert (!probe_bp_mispredict);
            end
        end
    end

    // ------------------------------------------------------------------
    // Reset behaviour (visible EXU control state; FV-012 EXU part)
    // ------------------------------------------------------------------
    always @(posedge clk) begin
        if (past_valid && rst_d) begin
            assert (exu_pc_curr == SCR1_RST_VECTOR);
            assert (!exu_busy_o);
            assert (!probe_queue_vd);
            assert (!exu_bht_upd_vd && !exu_btb_upd_vd && !exu_ibtb_upd_vd);
            assert (probe_btb_valid_q == '0);
            assert (probe_ibtb_valid_q == '0);
        end
    end

    // ------------------------------------------------------------------
    // Covers (non-vacuity under the same assumptions)
    // ------------------------------------------------------------------
    always @(posedge clk) begin
        if (past_valid && rst_n) begin
            // BHT training: taken and not-taken retired conditional branches
            cover (exu_bht_upd_vd && exu_bht_upd_taken);
            cover (exu_bht_upd_vd && !exu_bht_upd_taken);
            cover (exu_bht_upd_vd && probe_pc_curr_ff[1]);     // halfword PC
            cover (exu_bht_upd_vd && (probe_pc_curr_ff[BHT_IDX_W:1] != 10'd0));
            // BTB training classes and negative cases
            cover (exu_btb_upd_vd && q_branch && branch_taken_ref);
            cover (exu_btb_upd_vd && is_direct_jump);
            cover (exu_btb_upd_vd && exu_btb_upd_safe);
            cover (exu_btb_upd_vd && exu_btb_upd_rvclo);
            cover (q_branch && probe_queue_vd && !branch_taken_ref && probe_exu_rdy); // NT branch, no BTB
            cover (is_indirect_jump && probe_queue_vd && probe_exu_rdy && !exu_btb_upd_vd);
            // IBTB training: non-return indirect, and return (RTL trains both)
            cover (exu_ibtb_upd_vd && is_ind_nonret);
            cover (exu_ibtb_upd_vd && is_ret_cmd);
            cover (is_direct_jump && probe_queue_vd && probe_exu_rdy && !exu_ibtb_upd_vd);
            // non-retired / stalled instruction: no training (rdy=0 path).
            // A conditional branch is never stalled by the real IDU/EXU (its
            // IALU command is a compare, ialu_rdy=1), so the reachable
            // non-retire case is a stalled load/store or MUL/DIV; the
            // universal "no training when !retire" properties still cover the
            // hypothetical stalled branch input.
            cover (probe_queue_vd && !probe_exu_rdy && !exu_bht_upd_vd
                   && !exu_btb_upd_vd && !exu_ibtb_upd_vd);
            // trap/exception: exceptioning retired instruction, no training
            cover (probe_exu_exc_req && retire && !exu_bht_upd_vd && !exu_btb_upd_vd && !exu_ibtb_upd_vd);
            // IRQ coincident with retiring branch (branch retires; mepc=next PC)
            cover (retire && q_branch && exu_csr_take_irq);
            // mispredict / redirect classes
            cover (probe_bp_mispredict && jb_taken_ref);
            cover (probe_bp_mispredict && !jb_taken_ref);
            cover (redirect_mispred && exu_pc_new_req);
            cover (probe_ras_hit && is_ret_cmd);
            cover (probe_exu_bp_ras_vd && is_ret_cmd && !probe_ras_hit);
            cover (ibtb_hit_ref && is_ind_nonret);
            cover (probe_exu_bp_ibtb_vd && is_ind_nonret && !probe_ibtb_hit);
            cover (exu_csr_take_exc && exu_pc_new_req);
            cover (exu_csr_take_irq && exu_pc_new_req);
            cover (exu_pc_new_req && exu_csr_mret_instr);
            cover (exu_pc_new_req && redirect_fencei);
            // FV-016: coherent direct-jump BTB training; coherent BTB hit vs
            // target-mismatch witness for direct taken transfers.
            cover (exu_btb_upd_vd && is_direct_jump && (exu_btb_upd_target == jb_new_pc_ref));
            cover (direct_jump_vd && probe_exu_rdy && btb_hit
                   && (btb_target == jb_new_pc_ref) && !probe_bp_mispredict);
            cover (direct_taken_vd && probe_exu_rdy && btb_hit
                   && (btb_target != jb_new_pc_ref) && !probe_bp_mispredict);
            // stored predictor entries
            cover (probe_btb_valid_q[prev_btb_idx] && prev_btb_upd);
            cover (probe_ibtb_valid_q[prev_ibtb_idx] && prev_ibtb_upd);
        end
    end
endmodule
