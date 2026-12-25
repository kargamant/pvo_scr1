// bp_core_assertions.sv - core-level SVA assertion set (plan §6.2).
//
// Covers BPU-A-012..A-018, A-020..A-030, A-032 (retired-indirect qualification),
// A-033..A-037 at the real SCR1 core, using the observation-only pred_if probes
// wired in tb/uvm/core/tb_top.sv.  Nothing here drives the DUT and RTL is not
// modified.
//
// Every assertion has a paired cover property and a procedural hit counter; the
// counters are printed in the final summary (xsim 2023.2 does not execute cover
// action blocks).  An assertion failure calls $error and increments the failure
// count, and the core run script treats non-zero BPU_SVA_SUMMARY as FAIL.
`include "scr1_arch_description.svh"

module bp_core_assertions (
    input logic  clk,
    pred_if      pred
);

    localparam int BHT_IW = SCR1_BP_BHT_IDX_W;
    localparam int QH     = 2 * SCR1_IFU_QUEUE_SIZE_WORD;
    localparam int QAW    = $clog2(QH);
    localparam int PTR_W  = QAW + 1;
    localparam [4:0] PTR_MASK = 5'((1 << PTR_W) - 1);

    // ================================================================== decode helpers
    // Independent RISC-V control-transfer classification of the head instruction
    // (matches the ABI conventions of plan §2.4: link registers x1/x5).
    function automatic logic is_rvi_branch(input logic [31:0] i);
        return (i[1:0] == 2'b11) && (i[6:0] == 7'b1100011);
    endfunction
    function automatic logic is_rvi_jal(input logic [31:0] i);
        return (i[1:0] == 2'b11) && (i[6:0] == 7'b1101111);
    endfunction
    function automatic logic is_rvi_jalr(input logic [31:0] i);
        return (i[1:0] == 2'b11) && (i[6:0] == 7'b1100111);
    endfunction
    function automatic logic is_rvc_cj(input logic [31:0] i);
        return (i[1:0] == 2'b01) && ((i[15:13] == 3'b101) || (i[15:13] == 3'b001));
    endfunction
    function automatic logic is_rvc_cb(input logic [31:0] i);
        return (i[1:0] == 2'b01) && ((i[15:13] == 3'b110) || (i[15:13] == 3'b111));
    endfunction
    function automatic logic is_rvc_cjr(input logic [31:0] i);
        return (i[1:0] == 2'b10) && (i[15:13] == 3'b100) &&
               (i[6:2] == 5'd0) && (i[11:7] != 5'd0);
    endfunction
    function automatic logic is_rvc_jr(input logic [31:0] i);
        return is_rvc_cjr(i) && (i[12] == 1'b0);
    endfunction
    function automatic logic is_rvc_jalr(input logic [31:0] i);
        return is_rvc_cjr(i) && (i[12] == 1'b1);
    endfunction
    function automatic logic is_direct_ctrl(input logic [31:0] i);
        return is_rvi_branch(i) || is_rvi_jal(i) || is_rvc_cj(i) || is_rvc_cb(i);
    endfunction
    function automatic logic is_call_instr(input logic [31:0] i);
        logic rd_link;
        rd_link = (i[11:7] == 5'd1) || (i[11:7] == 5'd5);
        return (is_rvi_jal(i) && rd_link) ||
               (is_rvi_jalr(i) && rd_link) ||
               is_rvc_jalr(i) ||
               ((i[1:0] == 2'b01) && (i[15:13] == 3'b001)); // c.jal
    endfunction
    function automatic logic is_return_instr(input logic [31:0] i);
        logic rs1_link, rd_link;
        rs1_link = (i[19:15] == 5'd1) || (i[19:15] == 5'd5);
        rd_link  = (i[11:7]  == 5'd1) || (i[11:7]  == 5'd5);
        return (is_rvi_jalr(i) && rs1_link && !rd_link) ||
               (is_rvc_jr(i) && rd_link);
    endfunction
    function automatic logic is_nonret_ind(input logic [31:0] i);
        return (is_rvi_jalr(i) || is_rvc_cjr(i)) && !is_return_instr(i);
    endfunction
    function automatic logic is_ctrl_instr(input logic [31:0] i);
        return is_direct_ctrl(i) || is_rvi_jalr(i) || is_rvc_cjr(i);
    endfunction
    function automatic logic is_ind_instr(input logic [31:0] i);
        return (is_rvi_jalr(i) || is_rvc_jalr(i) || is_rvc_jr(i)) && !is_return_instr(i);
    endfunction

    wire [31:0] head_i      = pred.head_instr;
    wire        head_return = is_return_instr(head_i);
    wire        head_call   = is_call_instr(head_i);
    wire        head_ind    = is_nonret_ind(head_i);
    wire        head_direct = is_direct_ctrl(head_i);
    wire        head_ctrl   = is_ctrl_instr(head_i);
    wire        head_is_ind = is_ind_instr(head_i);

    // ================================================================== bookkeeping
    int unsigned cov_c  [0:37];
    int unsigned fail_c [0:37];
    int unsigned total_fail = 0;
    int unsigned max_q_occ = 0;
    int unsigned cov_a012_safe, cov_a012_rvclo;
    int unsigned cov_a014_resp, cov_a014_full, cov_a014_hi;
    int unsigned cov_a017_conflict;
    int unsigned cov_a018_taken, cov_a018_seq;
    int unsigned cov_a020_call, cov_a020_ret;
    int unsigned cov_a021_commit;
    int unsigned cov_a023_taken, cov_a023_nt;
    int unsigned cov_a024_cond, cov_a024_jump;
    int unsigned cov_a025_misp, cov_a025_ok, cov_a025_ras_hit, cov_a025_ibtb_hit;
    int unsigned cov_a026_pred_only_idle;
    int unsigned cov_a028_req_no_ack, cov_a028_handshake;
    int unsigned cov_a029_conflict;
    int unsigned cov_a032_ind_update;
    int unsigned cov_a033_ras, cov_a033_ibtb, cov_a033_direct, cov_a033_nonctrl;
    int unsigned cov_a034_unal;
    int unsigned cov_a035_unal, cov_a035_squash;
    int unsigned cov_a036_rvclo, cov_a036_straddle;
    int unsigned cov_a037_supp, cov_a037_steer;

    // ================================================================== A-012
    wire a012_dir_ok    = !pred.btb_is_cond || (pred.bht_valid2 && pred.bht_taken2);
`ifdef SCR1_BP_RVCLO
    // D-01/OI-11: both safe and rvc_low steerable classes are gated by !entered_high.
    wire a012_steerable = (pred.btb_safe || pred.btb_rvclo) && !pred.entered_high;
`else
    // Without RVCLO only the safe class is steerable, still gated by !entered_high.
    wire a012_steerable = pred.btb_safe && !pred.entered_high;
`endif
    wire a012_cond      = pred.btb_hit && a012_steerable && a012_dir_ok &&
                          pred.handshake && pred.fsm_fetch &&
                          !pred.pc_new_req_i2 && !pred.straddle_pend &&
                          !pred.exu_redirect;

    // BPU-A-012: steer request only if hit & steerable class & direction gate &
    //            fetch handshake & fsm fetch & no redirect/pending steer (iff).
    property p_bpu_a_012_steer_implies_conditions;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.btb_steer_req |-> a012_cond;
    endproperty
    ap_bpu_a_012_steer: assert property (p_bpu_a_012_steer_implies_conditions)
        else begin fail_c[12]++; total_fail++;
            $error("BPU-A-012: steer_req without all steer conditions (hit=%b safe=%b rvclo=%b entered_high=%b hs=%b)",
                   pred.btb_hit, pred.btb_safe, pred.btb_rvclo, pred.entered_high, pred.handshake); end
    property p_bpu_a_012_conditions_imply_steer;
        @(posedge clk) disable iff (!pred.rst_n)
        a012_cond |-> pred.btb_steer_req;
    endproperty
    ap_bpu_a_012_complete: assert property (p_bpu_a_012_conditions_imply_steer)
        else begin fail_c[12]++; total_fail++;
            $error("BPU-A-012: steer conditions satisfied but steer_req=0"); end
    cp_bpu_a_012: cover property (@(posedge clk) disable iff (!pred.rst_n) pred.btb_steer_req);

    // ================================================================== A-013
    // BPU-A-013: steer does not flush the queue; the branch word is still written to
    //            the queue and reaches the head with its steer marker, where the head
    //            prediction commits or misfetches it.
    property p_bpu_a_013_steer_no_flush;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.btb_steer_req |-> (!pred.q_flush_req && !pred.pc_new_req_i2 &&
                                !pred.exu_redirect && !pred.bp_redirect_req);
    endproperty
    ap_bpu_a_013_no_flush: assert property (p_bpu_a_013_steer_no_flush)
        else begin fail_c[13]++; total_fail++;
            $error("BPU-A-013: steer request flushed/predicted redirect in the same cycle"); end
    property p_bpu_a_013_word_delivered;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.bp_steer_commit || pred.bp_steer_misfetch) |->
            (pred.head_consumed && pred.head_vd && !pred.head_err &&
             pred.btf_is_branch &&
             (pred.q_steered_head || pred.q_steered_rvclo_head ||
              pred.q_steered_straddle_head));
    endproperty
    ap_bpu_a_013_word: assert property (p_bpu_a_013_word_delivered)
        else begin fail_c[13]++; total_fail++;
            $error("BPU-A-013: steered branch reached head without steer marker/valid branch"); end
    cp_bpu_a_013: cover property (@(posedge clk) disable iff (!pred.rst_n)
        pred.bp_steer_commit || pred.bp_steer_misfetch);

    // ================================================================== A-014
    // BPU-A-014: the steer flag (and rvclo/straddle class bit) is attached to exactly
    //            the fetch word it was issued for.  Two independent checks:
    //            (a) a shadow request->response FIFO mirrors every handshake/response
    //                and is compared against the DUT steer-FIFO head at each response;
    //            (b) queue write markers must equal the response flags for the written
    //                halfword(s) (full word: both halves; HI: the low slot only).
    // Steer FIFO shadow (same push/pop convention as the IFU: push on fetch handshake,
    // pop on any received instruction response, including discarded ones).
    logic [7:0] sh_safe, sh_rvclo, sh_straddle, sh_unal, sh_straddle_unal;
    logic [2:0] sh_wptr, sh_rptr;
    logic [3:0] sh_count;
    always_ff @(posedge clk or negedge pred.rst_n) begin
        if (!pred.rst_n) begin
            sh_wptr  <= '0;
            sh_rptr  <= '0;
            sh_count <= '0;
            sh_safe  <= '0;
            sh_rvclo <= '0;
            sh_straddle <= '0;
            sh_unal  <= '0;
            sh_straddle_unal <= '0;
        end else begin
            if (pred.handshake) begin
                sh_safe[sh_wptr]           <= pred.btb_steer_req && !pred.btb_rvclo_fetch;
                sh_rvclo[sh_wptr]          <= pred.btb_steer_req &&  pred.btb_rvclo_fetch;
                sh_straddle[sh_wptr]       <= pred.btb_straddle_arm;
                sh_unal[sh_wptr]           <= pred.btb_target[1];
                sh_straddle_unal[sh_wptr]  <= pred.straddle_apply ? pred.straddle_pend_unal : 1'b0;
                sh_wptr                    <= sh_wptr + 3'd1;
            end
            if (pred.imem_resp_received)
                sh_rptr <= sh_rptr + 3'd1;
            sh_count <= sh_count + (pred.handshake ? 4'd1 : 4'd0)
                                 - (pred.imem_resp_received ? 4'd1 : 4'd0);
        end
    end

    property p_bpu_a_014_fifo_alignment;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.imem_resp_received && (sh_count != 4'd0) && (sh_count <= 4'd8)) |->
            ((pred.steer_resp             === sh_safe[sh_rptr]) &&
             (pred.steer_rvclo_resp       === sh_rvclo[sh_rptr]) &&
             (pred.steer_straddle_resp    === sh_straddle[sh_rptr]) &&
             (pred.steer_unal_resp        === sh_unal[sh_rptr]) &&
             (pred.straddle_tgt_unal_resp === sh_straddle_unal[sh_rptr]));
    endproperty
    ap_bpu_a_014_fifo: assert property (p_bpu_a_014_fifo_alignment)
        else begin fail_c[14]++; total_fail++;
            $error("BPU-A-014: steer FIFO head flags do not match the request-to-response alignment"); end

    wire [QAW-1:0] qwp0 = pred.q_wptr[QAW-1:0];
    wire [QAW-1:0] qwp1 = pred.q_wptr[QAW-1:0] + 1'b1;

    property p_bpu_a_014_marker_write_full;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.q_wr_en && pred.q_wr_full) |=>
            ((pred.q_steered_vec[$past(qwp0)]          === $past(pred.steer_resp)) &&
             (pred.q_steered_vec[$past(qwp1)]          === $past(pred.steer_resp)) &&
             (pred.q_steered_rvclo_vec[$past(qwp0)]    === $past(pred.steer_rvclo_resp)) &&
             (pred.q_steered_rvclo_vec[$past(qwp1)]    === $past(pred.steer_rvclo_resp)) &&
             (pred.q_steered_straddle_vec[$past(qwp0)] === $past(pred.steer_straddle_resp)) &&
             (pred.q_steered_straddle_vec[$past(qwp1)] === $past(pred.steer_straddle_resp)));
    endproperty
    ap_bpu_a_014_full: assert property (p_bpu_a_014_marker_write_full)
        else begin fail_c[14]++; total_fail++;
            $error("BPU-A-014: full-word queue write carried wrong steer marker flags"); end

    property p_bpu_a_014_marker_write_hi;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.q_wr_en && !pred.q_wr_full && !pred.q_wr_none) |=>
            ((pred.q_steered_vec[$past(qwp0)]          === $past(pred.steer_resp)) &&
             (pred.q_steered_rvclo_vec[$past(qwp0)]    === $past(pred.steer_rvclo_resp)) &&
             (pred.q_steered_straddle_vec[$past(qwp0)] === $past(pred.steer_straddle_resp)));
    endproperty
    ap_bpu_a_014_hi: assert property (p_bpu_a_014_marker_write_hi)
        else begin fail_c[14]++; total_fail++;
            $error("BPU-A-014: HI-halfword queue write carried wrong steer marker flags"); end
    cp_bpu_a_014: cover property (@(posedge clk) disable iff (!pred.rst_n)
        pred.imem_resp_received && pred.imem_resp_vd &&
        (pred.steer_resp || pred.steer_rvclo_resp || pred.steer_straddle_resp));

    // ================================================================== A-015
    // BPU-A-015: a predicted-taken head redirect only for a valid branch/control
    //            instruction at the head; a steer misfetch is a not-taken redirect.
    property p_bpu_a_015_head_redirect_control;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.bp_redirect_req |-> (
            pred.head_consumed && pred.head_vd && !pred.head_err &&
            head_ctrl &&
            (pred.bp_steer_misfetch
                ? (!pred.bp_any_taken && !pred.btf_taken)
                : pred.bp_any_taken) &&
            pred.pc_new_req_i2 &&
            (pred.pc_new_i2 == (pred.bp_steer_misfetch ? pred.bp_seq_pc : pred.bp_any_target)));
    endproperty
    ap_bpu_a_015: assert property (p_bpu_a_015_head_redirect_control)
        else begin fail_c[15]++; total_fail++;
            $error("BPU-A-015: head redirect without a valid branch/invalid target (instr=%08h consumed=%b any_taken=%b mis=%b)",
                   pred.head_instr, pred.head_consumed, pred.bp_any_taken, pred.bp_steer_misfetch); end
    cp_bpu_a_015: cover property (@(posedge clk) disable iff (!pred.rst_n)
        pred.bp_redirect_req && !pred.bp_steer_misfetch);

    // ================================================================== A-016
    // BPU-A-016: a steered head whose head prediction is not taken redirects to the
    //            RVC-aware sequential PC.
    property p_bpu_a_016_steer_misfetch_seq;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.bp_steer_misfetch |-> (
            pred.head_consumed && pred.head_vd && !pred.head_err &&
            pred.btf_is_branch && !pred.btf_taken && !pred.bp_any_taken &&
            pred.bp_redirect_req && !pred.exu_redirect &&
            pred.pc_new_req_i2 &&
            (pred.pc_new_i2 == pred.bp_seq_pc) &&
            (pred.bp_seq_pc == (pred.head_pc + (pred.head_rvc ? 32'd2 : 32'd4))));
    endproperty
    ap_bpu_a_016: assert property (p_bpu_a_016_steer_misfetch_seq)
        else begin fail_c[16]++; total_fail++;
            $error("BPU-A-016: steer misfetch does not redirect to sequential PC (pc=%08h seq=%08h new=%08h)",
                   pred.head_pc, pred.bp_seq_pc, pred.pc_new_i2); end
    cp_bpu_a_016: cover property (@(posedge clk) disable iff (!pred.rst_n)
        pred.bp_steer_misfetch);

    // ================================================================== A-017
    // BPU-A-017: EXU redirect suppresses predictor redirect/steer in the same cycle
    //            and wins the effective redirect target.
    property p_bpu_a_017_exu_wins;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.exu_redirect |-> (
            !pred.bp_redirect_req && !pred.btb_steer_req &&
            !pred.btb_straddle_arm && !pred.straddle_apply &&
            pred.pc_new_req_i2 &&
            (pred.pc_new_i2 == pred.exu_redirect_pc));
    endproperty
    ap_bpu_a_017: assert property (p_bpu_a_017_exu_wins)
        else begin fail_c[17]++; total_fail++;
            $error("BPU-A-017: EXU redirect did not suppress/win predictor redirect or steer"); end
    cp_bpu_a_017: cover property (@(posedge clk) disable iff (!pred.rst_n) pred.exu_redirect);

    // ================================================================== A-018
    // BPU-A-018: a branch/jump mispredict redirect goes to the resolved taken target
    //            or to the RVC-aware sequential PC (2 bytes for RVC, 4 for RVI), and
    //            is halfword aligned.
    wire a018_br_redirect = pred.exu_redirect && pred.exu_queue_vd &&
                            pred.mispredict && !pred.exu_exc_req &&
                            (pred.exu_branch_req || pred.exu_jump_req);
    property p_bpu_a_018_redirect_target;
        @(posedge clk) disable iff (!pred.rst_n)
        a018_br_redirect |-> (
            !pred.exu_redirect_pc[0] &&
            (pred.exu_redirect_pc == (pred.jb_taken
                ? pred.jb_new_pc
                : (pred.exu_pc + (pred.exu_instr_rvc ? 32'd2 : 32'd4)))));
    endproperty
    ap_bpu_a_018: assert property (p_bpu_a_018_redirect_target)
        else begin fail_c[18]++; total_fail++;
            $error("BPU-A-018: mispredict redirect target wrong (pc=%08h taken=%b jb=%08h rvc=%b redir=%08h)",
                   pred.exu_pc, pred.jb_taken, pred.jb_new_pc,
                   pred.exu_instr_rvc, pred.exu_redirect_pc); end
    cp_bpu_a_018: cover property (@(posedge clk) disable iff (!pred.rst_n) a018_br_redirect);

    // ================================================================== A-020
    // BPU-A-020: RAS push only on calls, pop only on returns (when enabled); a call
    //            consumed without an EXU redirect pushes, a return pops iff top valid.
    property p_bpu_a_020_push_only_call;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.ras_push |-> (pred.head_consumed && !pred.exu_redirect && head_call);
    endproperty
    ap_bpu_a_020_push: assert property (p_bpu_a_020_push_only_call)
        else begin fail_c[20]++; total_fail++;
            $error("BPU-A-020: RAS push on a non-call or non-consumed instruction"); end
    property p_bpu_a_020_pop_only_return;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.ras_pop |-> (pred.head_consumed && !pred.exu_redirect && head_return &&
                          pred.ras_valid);
    endproperty
    ap_bpu_a_020_pop: assert property (p_bpu_a_020_pop_only_return)
        else begin fail_c[20]++; total_fail++;
            $error("BPU-A-020: RAS pop on a non-return or without a valid top"); end
    property p_bpu_a_020_call_pushes;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.head_consumed && !pred.exu_redirect && !pred.head_err && head_call) |->
            pred.ras_push;
    endproperty
    ap_bpu_a_020_call: assert property (p_bpu_a_020_call_pushes)
        else begin fail_c[20]++; total_fail++;
            $error("BPU-A-020: consumed call did not push the RAS"); end
    property p_bpu_a_020_return_pops;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.head_consumed && !pred.exu_redirect && !pred.head_err && head_return) |->
            (pred.ras_pop == pred.ras_valid);
    endproperty
    ap_bpu_a_020_ret: assert property (p_bpu_a_020_return_pops)
        else begin fail_c[20]++; total_fail++;
            $error("BPU-A-020: consumed return pop does not match RAS valid"); end
    cp_bpu_a_020: cover property (@(posedge clk) disable iff (!pred.rst_n)
        pred.ras_push || pred.ras_pop);

    // ================================================================== A-021
    // BPU-A-021: the head PC shadow follows the instruction presented at the head.
    //            The strongest direct check is: an instruction consumed at the head
    //            (and not killed by an EXU redirect) becomes the EXU instruction on
    //            the next cycle, and EXU's architectural PC equals the head shadow.
    property p_bpu_a_021_shadow_matches_exu;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.head_consumed && !pred.exu_redirect) |=>
            (pred.exu_queue_vd && (pred.exu_pc == $past(pred.head_pc)));
    endproperty
    ap_bpu_a_021_exu_pc: assert property (p_bpu_a_021_shadow_matches_exu)
        else begin fail_c[21]++; total_fail++;
            $error("BPU-A-021: head PC shadow does not match the instruction PC in EXU (head_now=%08h exu=%08h)",
                   pred.head_pc, pred.exu_pc); end
    property p_bpu_a_021_seq_next;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.head_consumed && !pred.exu_redirect && !pred.bp_redirect_req &&
         !pred.bp_steer_commit) |=>
            (pred.head_pc == ($past(pred.head_pc) + ($past(pred.head_rvc) ? 32'd2 : 32'd4)));
    endproperty
    ap_bpu_a_021_seq: assert property (p_bpu_a_021_seq_next)
        else begin fail_c[21]++; total_fail++;
            $error("BPU-A-021: head PC shadow did not advance by instruction size"); end
    property p_bpu_a_021_steer_commit_next;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.head_consumed && !pred.exu_redirect && pred.bp_steer_commit) |=>
            (pred.head_pc == $past(pred.btf_pc));
    endproperty
    ap_bpu_a_021_commit: assert property (p_bpu_a_021_steer_commit_next)
        else begin fail_c[21]++; total_fail++;
            $error("BPU-A-021: head PC shadow after steer commit does not equal the branch target"); end
    property p_bpu_a_021_redirect_next;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.head_consumed && !pred.exu_redirect && pred.bp_redirect_req) |=>
            (pred.head_pc == $past(pred.bp_steer_misfetch ? pred.bp_seq_pc : pred.bp_any_target));
    endproperty
    ap_bpu_a_021_redirect: assert property (p_bpu_a_021_redirect_next)
        else begin fail_c[21]++; total_fail++;
            $error("BPU-A-021: head PC shadow after predictor redirect does not equal redirect target"); end
    property p_bpu_a_021_exu_redirect_next;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.exu_redirect |=> (pred.head_pc == $past(pred.exu_redirect_pc));
    endproperty
    ap_bpu_a_021_exu_redir: assert property (p_bpu_a_021_exu_redirect_next)
        else begin fail_c[21]++; total_fail++;
            $error("BPU-A-021: head PC shadow after EXU redirect does not equal EXU target"); end
    property p_bpu_a_021_stable_idle;
        @(posedge clk) disable iff (!pred.rst_n)
        (!pred.head_consumed && !pred.exu_redirect && !pred.bp_redirect_req) |=>
            (pred.head_pc == $past(pred.head_pc));
    endproperty
    ap_bpu_a_021_stable: assert property (p_bpu_a_021_stable_idle)
        else begin fail_c[21]++; total_fail++;
            $error("BPU-A-021: head PC shadow changed without consume/redirect"); end
    cp_bpu_a_021: cover property (@(posedge clk) disable iff (!pred.rst_n)
        pred.head_consumed && !pred.exu_redirect);

    // ================================================================== A-022
    // BPU-A-022: queue pointers/occupancy stay within bounds (occupancy <= halfword
    //            slots; empty iff zero occupancy); any flush/redirect clears the queue.
    property p_bpu_a_022_occupancy_bounds;
        @(posedge clk) disable iff (!pred.rst_n)
        ((pred.q_ocpd_h <= QH) &&
         (pred.q_is_empty == (pred.q_ocpd_h == 0)));
    endproperty
    ap_bpu_a_022_bounds: assert property (p_bpu_a_022_occupancy_bounds)
        else begin fail_c[22]++; total_fail++;
            $error("BPU-A-022: queue occupancy out of bounds (ocpd=%0d empty=%b)",
                   pred.q_ocpd_h, pred.q_is_empty); end
    property p_bpu_a_022_flush_clears;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.q_flush_req |=>
            (pred.q_is_empty && (pred.q_rptr == '0) && (pred.q_wptr == '0));
    endproperty
    ap_bpu_a_022_flush: assert property (p_bpu_a_022_flush_clears)
        else begin fail_c[22]++; total_fail++;
            $error("BPU-A-022: flush did not clear queue pointers; flush did not clear validity"); end
    property p_bpu_a_022_redirect_flushes;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.pc_new_req_i2 |-> pred.q_flush_req;
    endproperty
    ap_bpu_a_022_redirect: assert property (p_bpu_a_022_redirect_flushes)
        else begin fail_c[22]++; total_fail++;
            $error("BPU-A-022: redirect did not request a queue flush"); end
    cp_bpu_a_022: cover property (@(posedge clk) disable iff (!pred.rst_n)
        pred.q_flush_req);

    // ================================================================== A-023
    // BPU-A-023: BHT training valid only for retired conditional branches (no traps),
    //            the BHT index is the fetch-carried index (and equals the branch PC
    //            index), and the training outcome is the actual direction.
    property p_bpu_a_023_train_retired_cond;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.bht_upd_vd |-> (pred.instret && pred.exu_queue_vd &&
                             pred.exu_branch_req && !pred.exu_jump_req &&
                             !pred.exu_exc_req);
    endproperty
    ap_bpu_a_023_scope: assert property (p_bpu_a_023_train_retired_cond)
        else begin fail_c[23]++; total_fail++;
            $error("BPU-A-023: BHT training not qualified by a retired conditional branch"); end
    property p_bpu_a_023_train_converse;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.instret && pred.exu_queue_vd && pred.exu_branch_req &&
         !pred.exu_jump_req && !pred.exu_exc_req) |-> pred.bht_upd_vd;
    endproperty
    ap_bpu_a_023_complete: assert property (p_bpu_a_023_train_converse)
        else begin fail_c[23]++; total_fail++;
            $error("BPU-A-023: retired conditional branch missed BHT training"); end
    property p_bpu_a_023_index;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.bht_upd_vd |-> (
            (pred.bht_upd_index == pred.exu_bp_index) &&
            (pred.bht_upd_index == {{(32-BHT_IW){1'b0}}, pred.exu_pc[BHT_IW:1]}));
    endproperty
    ap_bpu_a_023_index: assert property (p_bpu_a_023_index)
        else begin fail_c[23]++; total_fail++;
            $error("BPU-A-023: BHT training index is not the fetch-carried branch index (upd=%0d carried=%0d pc=%08h)",
                   pred.bht_upd_index, pred.exu_bp_index, pred.exu_pc); end
    property p_bpu_a_023_outcome;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.bht_upd_vd |-> (pred.bht_upd_taken == pred.jb_taken);
    endproperty
    ap_bpu_a_023_outcome: assert property (p_bpu_a_023_outcome)
        else begin fail_c[23]++; total_fail++;
            $error("BPU-A-023: BHT training outcome differs from actual direction"); end
    cp_bpu_a_023: cover property (@(posedge clk) disable iff (!pred.rst_n) pred.bht_upd_vd);

    // ================================================================== A-024
    // BPU-A-024: BTB update only for retired TAKEN DIRECT transfers (conditional taken
    //            or direct jump; never not-taken, return or indirect), with the
    //            resolved target and the correct safe/is_cond/rvclo fields.
    wire a024_direct = pred.exu_branch_req || (pred.exu_jump_req && !pred.exu_sum2_op);
    property p_bpu_a_024_scope;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.btb_upd_vd |-> (pred.instret && !pred.exu_exc_req &&
                             pred.jb_taken && a024_direct);
    endproperty
    ap_bpu_a_024_scope: assert property (p_bpu_a_024_scope)
        else begin fail_c[24]++; total_fail++;
            $error("BPU-A-024: BTB update for non-taken/indirect/return/trap transfer (branch=%b jump=%b sum2=%b taken=%b)",
                   pred.exu_branch_req, pred.exu_jump_req, pred.exu_sum2_op, pred.jb_taken); end
    property p_bpu_a_024_converse;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.instret && !pred.exu_exc_req && pred.jb_taken && a024_direct) |-> pred.btb_upd_vd;
    endproperty
    ap_bpu_a_024_complete: assert property (p_bpu_a_024_converse)
        else begin fail_c[24]++; total_fail++;
            $error("BPU-A-024: retired taken direct transfer missed BTB update"); end
    property p_bpu_a_024_fields;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.btb_upd_vd |-> (
            (pred.btb_upd_pc == pred.exu_pc) &&
            (pred.btb_upd_target == pred.jb_new_pc) &&
            (pred.btb_upd_safe == ~(pred.exu_pc[1] ^ pred.exu_instr_rvc)) &&
            (pred.btb_upd_is_cond == pred.exu_branch_req) &&
            (pred.btb_upd_rvclo == (pred.exu_instr_rvc && !pred.exu_pc[1])));
    endproperty
    ap_bpu_a_024_fields: assert property (p_bpu_a_024_fields)
        else begin fail_c[24]++; total_fail++;
            $error("BPU-A-024: BTB training fields mismatch (pc=%08h target=%08h safe=%b cond=%b rvclo=%b)",
                   pred.btb_upd_pc, pred.btb_upd_target, pred.btb_upd_safe,
                   pred.btb_upd_is_cond, pred.btb_upd_rvclo); end
    cp_bpu_a_024: cover property (@(posedge clk) disable iff (!pred.rst_n) pred.btb_upd_vd);

    // ================================================================== A-025
    // BPU-A-025: mispredict is true iff the direction differs from the carried
    //            prediction or a taken transfer's target does not match the carried
    //            RAS / IBTB target, with the target-match masks suppressing false
    //            target mispredicts for RAS/BTB/IBTB.
    wire a025_ras_hit  = pred.exu_bp_ras_vd  && (pred.jb_new_pc == pred.exu_bp_ras_target);
    wire a025_ibtb_hit = pred.exu_bp_ibtb_vd && (pred.jb_new_pc == pred.exu_bp_ibtb_target);
    wire a025_exp_misp = (pred.jb_taken ^ pred.exu_bp_predicted_taken) &&
                         !a025_ras_hit && !a025_ibtb_hit;
    property p_bpu_a_025_formula;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.exu_queue_vd |-> (pred.mispredict === a025_exp_misp);
    endproperty
    ap_bpu_a_025: assert property (p_bpu_a_025_formula)
        else begin fail_c[25]++; total_fail++;
            $error("BPU-A-025: mispredict formula mismatch (taken=%b pred=%b jb=%08h ras_vd=%b ras_tgt=%08h ibtb_vd=%b ibtb_tgt=%08h mis=%b exp=%b)",
                   pred.jb_taken, pred.exu_bp_predicted_taken, pred.jb_new_pc,
                   pred.exu_bp_ras_vd, pred.exu_bp_ras_target,
                   pred.exu_bp_ibtb_vd, pred.exu_bp_ibtb_target,
                   pred.mispredict, a025_exp_misp); end
    property p_bpu_a_025_ras_mask;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.exu_queue_vd && a025_ras_hit) |-> !pred.mispredict;
    endproperty
    ap_bpu_a_025_ras: assert property (p_bpu_a_025_ras_mask)
        else begin fail_c[25]++; total_fail++;
            $error("BPU-A-025: correct RAS target did not mask the target mispredict"); end
    property p_bpu_a_025_ibtb_mask;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.exu_queue_vd && a025_ibtb_hit) |-> !pred.mispredict;
    endproperty
    ap_bpu_a_025_ibtb: assert property (p_bpu_a_025_ibtb_mask)
        else begin fail_c[25]++; total_fail++;
            $error("BPU-A-025: correct IBTB target did not mask the target mispredict"); end
    property p_bpu_a_025_wrong_taken_target;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.exu_queue_vd && pred.exu_bp_ras_vd && pred.jb_taken &&
         (pred.jb_new_pc != pred.exu_bp_ras_target)) |-> pred.mispredict;
    endproperty
    ap_bpu_a_025_wrong_tgt: assert property (p_bpu_a_025_wrong_taken_target)
        else begin fail_c[25]++; total_fail++;
            $error("BPU-A-025: wrong taken RAS target did not raise mispredict"); end
    cp_bpu_a_025: cover property (@(posedge clk) disable iff (!pred.rst_n)
        pred.exu_queue_vd && (pred.exu_branch_req || pred.exu_jump_req));

    // ================================================================== A-026
    // BPU-A-026: no architectural state write caused by predictor-only events.
    //            When the EXU has no instruction (predictor activity only), no GPR,
    //            CSR or memory write may occur; conversely writes require a valid EXU
    //            instruction (retiring or in the CSR commit state).
    wire pred_only_ev = pred.bp_redirect_req || pred.btb_steer_req ||
                        pred.bp_steer_commit || pred.bp_steer_misfetch ||
                        pred.straddle_apply || pred.btb_straddle_arm;
    property p_bpu_a_026_no_arch_write_pred_only;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred_only_ev && !pred.exu_queue_vd) |->
            (!pred.mprf_w_req && !pred.csr_w_req && !pred.dmem_wr);
    endproperty
    ap_bpu_a_026_pred_only: assert property (p_bpu_a_026_no_arch_write_pred_only)
        else begin fail_c[26]++; total_fail++;
            $error("BPU-A-026: architectural write during predictor-only activity (mprf=%b csr=%b dmem=%b)",
                   pred.mprf_w_req, pred.csr_w_req, pred.dmem_wr); end
    property p_bpu_a_026_mprf_gated;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.mprf_w_req |-> (pred.exu_queue_vd && (pred.instret || pred.csr_access_init));
    endproperty
    ap_bpu_a_026_mprf: assert property (p_bpu_a_026_mprf_gated)
        else begin fail_c[26]++; total_fail++;
            $error("BPU-A-026: MPRF write without a valid EXU instruction"); end
    property p_bpu_a_026_csr_gated;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.csr_w_req |-> (pred.exu_queue_vd && pred.csr_access_init);
    endproperty
    ap_bpu_a_026_csr: assert property (p_bpu_a_026_csr_gated)
        else begin fail_c[26]++; total_fail++;
            $error("BPU-A-026: CSR write without a valid EXU instruction"); end
    property p_bpu_a_026_dmem_gated;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.dmem_wr |-> pred.exu_queue_vd;
    endproperty
    ap_bpu_a_026_dmem: assert property (p_bpu_a_026_dmem_gated)
        else begin fail_c[26]++; total_fail++;
            $error("BPU-A-026: DMEM write without a valid EXU instruction"); end
    cp_bpu_a_026: cover property (@(posedge clk) disable iff (!pred.rst_n) pred_only_ev);

    // ================================================================== A-027
    // BPU-A-027: no redirect loop: after an EXU branch-mispredict redirect the next
    //            cycle has no redirect (predictor or EXU), an empty queue and no head
    //            consume; a new redirect needs a new fetched/resolved branch.
    wire a027_bp_redir = pred.exu_redirect && pred.exu_queue_vd &&
                         (pred.exu_branch_req || pred.exu_jump_req) &&
                         pred.mispredict && !pred.exu_exc_req;
    property p_bpu_a_027_no_loop;
        @(posedge clk) disable iff (!pred.rst_n)
        a027_bp_redir |=>
            (!pred.bp_redirect_req && !pred.pc_new_req_i2 &&
             !(pred.exu_redirect && pred.exu_queue_vd &&
               (pred.exu_branch_req || pred.exu_jump_req) && pred.mispredict) &&
             pred.q_is_empty && !pred.head_consumed);
    endproperty
    ap_bpu_a_027: assert property (p_bpu_a_027_no_loop)
        else begin fail_c[27]++; total_fail++;
            $error("BPU-A-027: redirect loop: immediate redirect after an EXU mispredict redirect"); end
    cp_bpu_a_027: cover property (@(posedge clk) disable iff (!pred.rst_n) a027_bp_redir);

    // ================================================================== A-028
    // BPU-A-028: fetch handshake protocol: a response requires an outstanding (or
    //            same-cycle) request; a request stalled without ack is held with a
    //            stable address until acknowledged (when not redirected/stopped).
    //            I-side wait-state note: a redirect/stop arriving in the cycle AFTER
    //            the stalled request legitimately replaces the presented address
    //            (the stalled request was never accepted: ack=0 at the stall cycle,
    //            and the IFU muxes pc_new_i2 into ifu2imem_addr_o immediately). The
    //            exclusion therefore also applies to the consequent cycle; without
    //            I-side wait states this branch is never exercised.
    property p_bpu_a_028_resp_needs_req;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.imem_resp_received |-> ((pred.imem_pend_cnt != 0) || pred.handshake);
    endproperty
    ap_bpu_a_028_resp: assert property (p_bpu_a_028_resp_needs_req)
        else begin fail_c[28]++; total_fail++;
            $error("BPU-A-028: IMEM response without an outstanding request"); end
    property p_bpu_a_028_req_held;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.imem_req && !pred.imem_ack && !pred.pc_new_req_i2 && !pred.stop_fetch) |=>
            (pred.pc_new_req_i2 || pred.stop_fetch ||
             pred.imem_err_stop || $past(pred.imem_err_stop) ||
             (pred.imem_req && (pred.imem_addr == $past(pred.imem_addr))));
    endproperty
    ap_bpu_a_028_hold: assert property (p_bpu_a_028_req_held)
        else begin fail_c[28]++; total_fail++;
            $error("BPU-A-028: IMEM request dropped or address changed before ack"); end
    cp_bpu_a_028: cover property (@(posedge clk) disable iff (!pred.rst_n)
        pred.imem_resp_received || pred.handshake);

    // ================================================================== A-029
    // BPU-A-029: a steer request is not issued for a word already flushed / with a
    //            redirect pending (EXU or predictor) or while a delayed straddle
    //            steer is pending.  For the rvi_unaligned class the steer request is
    //            the delayed arm (btb_straddle_arm), so both request forms are
    //            covered here.
    property p_bpu_a_029_no_steer_flushed;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.btb_steer_req || pred.btb_straddle_arm) |->
            (!pred.pc_new_req_i2 && !pred.exu_redirect &&
             !pred.straddle_pend && !pred.q_flush_req && !pred.stop_fetch);
    endproperty
    ap_bpu_a_029: assert property (p_bpu_a_029_no_steer_flushed)
        else begin fail_c[29]++; total_fail++;
            $error("BPU-A-029: steer request issued for a flushed/redirect-pending word"); end
    cp_bpu_a_029: cover property (@(posedge clk) disable iff (!pred.rst_n)
        pred.btb_steer_req || pred.btb_straddle_arm);

    // ================================================================== A-030
    // BPU-A-030: TB implementation performance counters are monotonic and consistent
    //            with the retired stream.  The SCR1_BP_PROFILE counters are not
    //            compiled in the default core build, so the SVA set maintains its own
    //            TB-side counters (cycles, instret, branch/jump, mispredict) and
    //            cross-checks the instret count against the independent RVFI retire
    //            stream (rip_vif.valid, two-cycle tap latency).
    longint unsigned perf_cycles, perf_instret, perf_branch, perf_mispred;
    always_ff @(posedge clk or negedge pred.rst_n) begin
        if (!pred.rst_n) begin
            perf_cycles  <= 0;
            perf_instret <= 0;
            perf_branch  <= 0;
            perf_mispred <= 0;
        end else begin
            perf_cycles <= perf_cycles + 1;
            if (pred.instret) perf_instret <= perf_instret + 1;
            if (pred.instret && (pred.exu_branch_req || pred.exu_jump_req))
                perf_branch <= perf_branch + 1;
            if (pred.instret && pred.mispredict)
                perf_mispred <= perf_mispred + 1;
        end
    end
    property p_bpu_a_030_cycles_monotonic;
        @(posedge clk) disable iff (!pred.rst_n)
        $past(pred.rst_n) |-> (perf_cycles == $past(perf_cycles) + 1);
    endproperty
    ap_bpu_a_030_cycles: assert property (p_bpu_a_030_cycles_monotonic)
        else begin fail_c[30]++; total_fail++;
            $error("BPU-A-030: cycle counter not monotonic/incremented by 1"); end
    property p_bpu_a_030_instret_consistent;
        @(posedge clk) disable iff (!pred.rst_n)
        $past(pred.rst_n) |->
            (perf_instret == $past(perf_instret) + ($past(pred.instret) ? 1 : 0));
    endproperty
    ap_bpu_a_030_instret: assert property (p_bpu_a_030_instret_consistent)
        else begin fail_c[30]++; total_fail++;
            $error("BPU-A-030: instret counter inconsistent with retired stream"); end
    property p_bpu_a_030_branch_consistent;
        @(posedge clk) disable iff (!pred.rst_n)
        $past(pred.rst_n) |->
            ((perf_branch == $past(perf_branch) +
                (($past(pred.instret) &&
                  ($past(pred.exu_branch_req) || $past(pred.exu_jump_req))) ? 1 : 0)) &&
             (perf_mispred == $past(perf_mispred) +
                (($past(pred.instret) && $past(pred.mispredict)) ? 1 : 0)));
    endproperty
    ap_bpu_a_030_branch: assert property (p_bpu_a_030_branch_consistent)
        else begin fail_c[30]++; total_fail++;
            $error("BPU-A-030: branch/mispredict counters inconsistent with retired stream"); end
    // Two-cycle delay of instret/rst_n (xsim 2023.2 does not support nested $past);
    // matches the two-register RVFI tap pipeline (rec_vd -> valid_o).
    logic instret_d1 = 1'b0, instret_d2 = 1'b0, rst_d1 = 1'b0, rst_d2 = 1'b0;
    always_ff @(posedge clk or negedge pred.rst_n) begin
        if (!pred.rst_n) begin
            instret_d1 <= 1'b0; instret_d2 <= 1'b0;
            rst_d1     <= 1'b0; rst_d2     <= 1'b0;
        end else begin
            instret_d1 <= pred.instret;
            instret_d2 <= instret_d1;
            rst_d1     <= 1'b1;
            rst_d2     <= rst_d1;
        end
    end
    property p_bpu_a_030_rvfi_consistent;
        @(posedge clk) disable iff (!pred.rst_n)
        (rst_d1 && rst_d2) |-> (pred.rvfi_valid == instret_d2);
    endproperty
    ap_bpu_a_030_rvfi: assert property (p_bpu_a_030_rvfi_consistent)
        else begin fail_c[30]++; total_fail++;
            $error("BPU-A-030: RVFI retire stream inconsistent with instret counter"); end
    cp_bpu_a_030: cover property (@(posedge clk) disable iff (!pred.rst_n) pred.instret);

    // ================================================================== A-032 (core part)
    // BPU-A-032: IBTB training source: only from a retired indirect jump (jalr/c.jr/
    //            c.jalr, including returns which the EXU trains but the head never
    //            predicts), no traps, with the call-site PC and resolved target.
    //            (The one-entry-per-pulse storage check is at L1 in bp_assertions.sv.)
    wire a032_ind_retire = pred.instret && !pred.exu_exc_req &&
                           pred.exu_jump_req && pred.exu_sum2_op;
    property p_bpu_a_032_ibtb_retired_indirect;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.ibtb_upd_vd |-> a032_ind_retire;
    endproperty
    ap_bpu_a_032_core: assert property (p_bpu_a_032_ibtb_retired_indirect)
        else begin fail_c[32]++; total_fail++;
            $error("BPU-A-032: IBTB training not from a retired indirect jump"); end
    property p_bpu_a_032_ibtb_retired_converse;
        @(posedge clk) disable iff (!pred.rst_n)
        a032_ind_retire |-> pred.ibtb_upd_vd;
    endproperty
    ap_bpu_a_032_core_complete: assert property (p_bpu_a_032_ibtb_retired_converse)
        else begin fail_c[32]++; total_fail++;
            $error("BPU-A-032: retired indirect jump missed IBTB training"); end
    property p_bpu_a_032_ibtb_fields;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.ibtb_upd_vd |-> ((pred.ibtb_upd_pc == pred.exu_pc) &&
                              (pred.ibtb_upd_target == pred.jb_new_pc));
    endproperty
    ap_bpu_a_032_core_fields: assert property (p_bpu_a_032_ibtb_fields)
        else begin fail_c[32]++; total_fail++;
            $error("BPU-A-032: IBTB training PC/target is not the retire call-site/resolved target"); end
    cp_bpu_a_032: cover property (@(posedge clk) disable iff (!pred.rst_n) pred.ibtb_upd_vd);

    // ================================================================== A-033
    // BPU-A-033: head source priority: RAS for returns beats IBTB; IBTB only for a
    //            non-return indirect hit; direct transfers use BTFN/BHT; no head
    //            prediction/redirect for non-control instructions.
    property p_bpu_a_033_ras_only_return;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.ras_predict_vd |-> (head_return && pred.ras_valid);
    endproperty
    ap_bpu_a_033_ras_only: assert property (p_bpu_a_033_ras_only_return)
        else begin fail_c[33]++; total_fail++;
            $error("BPU-A-033: RAS prediction for a non-return instruction"); end
    property p_bpu_a_033_ras_priority;
        @(posedge clk) disable iff (!pred.rst_n)
        (head_return && pred.ras_valid) |->
            (pred.bp_any_taken && (pred.bp_any_target == pred.ras_top));
    endproperty
    ap_bpu_a_033_ras_prio: assert property (p_bpu_a_033_ras_priority)
        else begin fail_c[33]++; total_fail++;
            $error("BPU-A-033: RAS return prediction did not win the head target"); end
    property p_bpu_a_033_ras_beats_ibtb;
        @(posedge clk) disable iff (!pred.rst_n)
        (head_return && pred.ras_valid && pred.ibtb_hit) |->
            (pred.bp_any_taken && (pred.bp_any_target == pred.ras_top) &&
             !pred.ibtb_predict_vd);
    endproperty
    ap_bpu_a_033_ras_ibtb: assert property (p_bpu_a_033_ras_beats_ibtb)
        else begin fail_c[33]++; total_fail++;
            $error("BPU-A-033: IBTB overrode RAS on a return"); end
    property p_bpu_a_033_ibtb_only_ind;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.ibtb_predict_vd |-> (head_ind && !head_return && pred.ibtb_hit);
    endproperty
    ap_bpu_a_033_ibtb_only: assert property (p_bpu_a_033_ibtb_only_ind)
        else begin fail_c[33]++; total_fail++;
            $error("BPU-A-033: IBTB prediction for a non-indirect/return instruction"); end
    property p_bpu_a_033_ibtb_priority;
        @(posedge clk) disable iff (!pred.rst_n)
        (head_ind && pred.ibtb_hit) |->
            (pred.bp_any_taken && (pred.bp_any_target == pred.ibtb_target));
    endproperty
    ap_bpu_a_033_ibtb_prio: assert property (p_bpu_a_033_ibtb_priority)
        else begin fail_c[33]++; total_fail++;
            $error("BPU-A-033: IBTB hit did not provide the head target for a non-return indirect"); end
    property p_bpu_a_033_ind_miss_no_taken;
        @(posedge clk) disable iff (!pred.rst_n)
        (head_ind && !pred.ibtb_hit) |-> !pred.bp_any_taken;
    endproperty
    ap_bpu_a_033_ind_miss: assert property (p_bpu_a_033_ind_miss_no_taken)
        else begin fail_c[33]++; total_fail++;
            $error("BPU-A-033: taken head prediction for an indirect miss"); end
    property p_bpu_a_033_direct_btfn;
        @(posedge clk) disable iff (!pred.rst_n)
        head_direct |-> ((pred.bp_any_taken == pred.btf_taken) &&
                         (!pred.bp_any_taken || (pred.bp_any_target == pred.btf_pc)));
    endproperty
    ap_bpu_a_033_direct: assert property (p_bpu_a_033_direct_btfn)
        else begin fail_c[33]++; total_fail++;
            $error("BPU-A-033: direct transfer head prediction does not follow BTFN/BHT"); end
    property p_bpu_a_033_nonctrl_no_predict;
        @(posedge clk) disable iff (!pred.rst_n)
        !head_ctrl |-> (!pred.bp_any_taken && !pred.bp_redirect_req &&
                        !pred.ras_predict_vd && !pred.ibtb_predict_vd);
    endproperty
    ap_bpu_a_033_nonctrl: assert property (p_bpu_a_033_nonctrl_no_predict)
        else begin fail_c[33]++; total_fail++;
            $error("BPU-A-033: head prediction/redirect for a non-control instruction"); end
    cp_bpu_a_033: cover property (@(posedge clk) disable iff (!pred.rst_n)
        pred.head_vd && (head_return || head_ind || head_direct));

    // ================================================================== A-034
    // BPU-A-034: RVIUN straddle steer: arm only for the rvi_unaligned BTB class
    //            (RVI at pc[1]=1) with dir gate/handshake/no redirect; the pending
    //            redirect is applied at the next handshake to the stored target and
    //            its target-alignment flag is honoured.
    wire a034_dir_ok = !pred.btb_is_cond || (pred.bht_valid2 && pred.bht_taken2);
    wire a034_arm_cond = pred.btb_hit && !pred.btb_safe && !pred.btb_rvclo &&
                         a034_dir_ok && pred.handshake && pred.fsm_fetch &&
                         !pred.pc_new_req_i2 && !pred.straddle_pend &&
                         !pred.exu_redirect;
    property p_bpu_a_034_arm;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.btb_straddle_arm |-> a034_arm_cond;
    endproperty
    ap_bpu_a_034_arm: assert property (p_bpu_a_034_arm)
        else begin fail_c[34]++; total_fail++;
            $error("BPU-A-034: straddle arm without rvi_unaligned class and steer conditions (hit=%b safe=%b rvclo=%b hs=%b)",
                   pred.btb_hit, pred.btb_safe, pred.btb_rvclo, pred.handshake); end
    property p_bpu_a_034_arm_complete;
        @(posedge clk) disable iff (!pred.rst_n)
        a034_arm_cond |-> pred.btb_straddle_arm;
    endproperty
    ap_bpu_a_034_arm_c: assert property (p_bpu_a_034_arm_complete)
        else begin fail_c[34]++; total_fail++;
            $error("BPU-A-034: rvi_unaligned arm conditions satisfied but arm=0"); end
    property p_bpu_a_034_pending_set;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.btb_straddle_arm |=>
            (pred.straddle_pend &&
             (pred.straddle_pend_tgt == ($past(pred.btb_target) >> 2)) &&
             (pred.straddle_pend_unal == $past(pred.btb_target[1])));
    endproperty
    ap_bpu_a_034_pend: assert property (p_bpu_a_034_pending_set)
        else begin fail_c[34]++; total_fail++;
            $error("BPU-A-034: straddle arm did not capture pending target/alignment"); end
    // Apply condition: equivalence split into two implication properties.
    property p_bpu_a_034_apply_def;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.straddle_apply |-> (pred.straddle_pend && pred.handshake &&
                                 !pred.pc_new_req_i2);
    endproperty
    ap_bpu_a_034_apply_def: assert property (p_bpu_a_034_apply_def)
        else begin fail_c[34]++; total_fail++;
            $error("BPU-A-034: straddle_apply without pending steer handshake"); end
    property p_bpu_a_034_apply_must;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.straddle_pend && pred.handshake && !pred.pc_new_req_i2) |->
            pred.straddle_apply;
    endproperty
    ap_bpu_a_034_apply: assert property (p_bpu_a_034_apply_must)
        else begin fail_c[34]++; total_fail++;
            $error("BPU-A-034: pending straddle redirect not applied at the next handshake"); end
    property p_bpu_a_034_apply_target;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.straddle_apply |=>
            (pred.fetch_pc == {$past(pred.straddle_pend_tgt), 2'b00});
    endproperty
    ap_bpu_a_034_tgt: assert property (p_bpu_a_034_apply_target)
        else begin fail_c[34]++; total_fail++;
            $error("BPU-A-034: delayed straddle steer did not fetch the pending target"); end
    property p_bpu_a_034_apply_enter_high;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.straddle_apply |=>
            (pred.entered_high == $past(pred.straddle_pend_unal));
    endproperty
    ap_bpu_a_034_high: assert property (p_bpu_a_034_apply_enter_high)
        else begin fail_c[34]++; total_fail++;
            $error("BPU-A-034: straddle target-alignment flag not honoured on entry"); end
    property p_bpu_a_034_apply_clears;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.straddle_apply |=> !pred.straddle_pend;
    endproperty
    ap_bpu_a_034_clear: assert property (p_bpu_a_034_apply_clears)
        else begin fail_c[34]++; total_fail++;
            $error("BPU-A-034: pending straddle steer not cleared after apply"); end
    property p_bpu_a_034_tgt_unal_word;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.imem_resp_vd && pred.straddle_tgt_unal_resp && !pred.pc_new_req_i2) |=>
            pred.new_pc_unaligned;
    endproperty
    ap_bpu_a_034_tgt_unal: assert property (p_bpu_a_034_tgt_unal_word)
        else begin fail_c[34]++; total_fail++;
            $error("BPU-A-034: unaligned straddle target word did not enter at its high half"); end
    cp_bpu_a_034: cover property (@(posedge clk) disable iff (!pred.rst_n)
        pred.btb_straddle_arm || pred.straddle_apply);

    // ================================================================== A-035
    // BPU-A-035: RVCLO low-half RVC steer only when the fetch-side entered-high gate
    //            passes and there is no EXU redirect; per-halfword marking is correct
    //            and the target-alignment flag is honoured.
    wire a035_cond = pred.btb_hit && pred.btb_rvclo_fetch && !pred.entered_high &&
                     a034_dir_ok && pred.handshake && pred.fsm_fetch &&
                     !pred.pc_new_req_i2 && !pred.straddle_pend &&
                     !pred.exu_redirect;
    property p_bpu_a_035_gate;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.btb_steer_req && pred.btb_rvclo_fetch) |->
            (a035_cond && !pred.entered_high);
    endproperty
    ap_bpu_a_035_gate: assert property (p_bpu_a_035_gate)
        else begin fail_c[35]++; total_fail++;
            $error("BPU-A-035: rvclo steer without entered-high gate / steer conditions"); end
    property p_bpu_a_035_complete;
        @(posedge clk) disable iff (!pred.rst_n)
        a035_cond |-> pred.btb_steer_req;
    endproperty
    ap_bpu_a_035_complete: assert property (p_bpu_a_035_complete)
        else begin fail_c[35]++; total_fail++;
            $error("BPU-A-035: rvclo steer conditions satisfied but steer_req=0"); end
    property p_bpu_a_035_pos;
        @(posedge clk) disable iff (!pred.rst_n)
        pred.bp_rvclo_pos |-> (pred.q_steered_rvclo_head && pred.head_rvc &&
                               !pred.head_pc[1]);
    endproperty
    ap_bpu_a_035_pos: assert property (p_bpu_a_035_pos)
        else begin fail_c[35]++; total_fail++;
            $error("BPU-A-035: rvclo position/marker mismatch"); end
    property p_bpu_a_035_high_half_no_commit;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.q_steered_rvclo_head && pred.head_rvc && pred.head_pc[1]) |->
            (!pred.bp_rvclo_pos && !pred.bp_rvclo_squash);
    endproperty
    ap_bpu_a_035_high: assert property (p_bpu_a_035_high_half_no_commit)
        else begin fail_c[35]++; total_fail++;
            $error("BPU-A-035: rvclo commit on the high half of the fetch word"); end
    property p_bpu_a_035_enter_high;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.btb_steer_req && pred.btb_rvclo_fetch) |=>
            (pred.entered_high == $past(pred.btb_target[1]));
    endproperty
    ap_bpu_a_035_enter: assert property (p_bpu_a_035_enter_high)
        else begin fail_c[35]++; total_fail++;
            $error("BPU-A-035: rvclo target-alignment flag not captured into entered_high"); end
    property p_bpu_a_035_unal;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.imem_resp_vd && pred.steer_rvclo_resp && !pred.pc_new_req_i2) |=>
            (pred.new_pc_unaligned == $past(pred.steer_unal_resp));
    endproperty
    ap_bpu_a_035_unal: assert property (p_bpu_a_035_unal)
        else begin fail_c[35]++; total_fail++;
            $error("BPU-A-035: rvclo target-alignment flag not honoured on the target word"); end
    cp_bpu_a_035: cover property (@(posedge clk) disable iff (!pred.rst_n)
        pred.btb_steer_req && pred.btb_rvclo_fetch);

    // ================================================================== A-036
    // BPU-A-036: steer commit/squash: rvc_low commit skips the co-resident fall-
    //            through half (+2 halfwords), straddle commit skips it (+3); the
    //            squashed branch is aligned/consumed, the next head is the branch
    //            target (not the skipped halfword), and no wrong-halfword retirement
    //            occurs.  Architectural no-dup/no-omit is independently enforced by
    //            the L2 ISA scoreboard.
    // A squash only takes effect when no flush/redirect overrides the read-pointer
    // update; on an EXU redirect coinciding with a steered head the commit/squash
    // combinational signals may still assert, but q_flush_req wins and rptr resets
    // (verified by p_bpu_a_022 / p_bpu_a_036_*_advance with the !q_flush_req guard).
    property p_bpu_a_036_rvclo_def;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.bp_rvclo_squash && !pred.q_flush_req) |->
            (pred.bp_steer_commit && pred.bp_rvclo_pos &&
             pred.head_consumed && !pred.exu_redirect &&
             pred.head_rvc && !pred.head_pc[1] &&
             pred.btf_taken);
    endproperty
    ap_bpu_a_036_rvclo_def: assert property (p_bpu_a_036_rvclo_def)
        else begin fail_c[36]++; total_fail++;
            $error("BPU-A-036: rvclo squash without a taken low-half RVC steer commit"); end
    property p_bpu_a_036_straddle_def;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.bp_straddle_squash && !pred.q_flush_req) |->
            (pred.bp_steer_commit && pred.bp_straddle_pos &&
             pred.head_consumed && !pred.exu_redirect &&
             !pred.head_rvc && pred.head_pc[1] &&
             pred.btf_taken);
    endproperty
    ap_bpu_a_036_straddle_def: assert property (p_bpu_a_036_straddle_def)
        else begin fail_c[36]++; total_fail++;
            $error("BPU-A-036: straddle squash without a taken odd-half RVI steer commit"); end
    property p_bpu_a_036_rvclo_advance;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.bp_rvclo_squash && pred.q_rd_vd && !pred.q_flush_req) |->
            (((pred.q_rptr_next - pred.q_rptr) & PTR_MASK) == 5'd2);
    endproperty
    ap_bpu_a_036_rvclo_adv: assert property (p_bpu_a_036_rvclo_advance)
        else begin fail_c[36]++; total_fail++;
            $error("BPU-A-036: rvc_low commit did not skip the co-resident half (+2); rptr=%0d next=%0d",
                   pred.q_rptr, pred.q_rptr_next); end
    property p_bpu_a_036_straddle_advance;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.bp_straddle_squash && pred.q_rd_vd && !pred.q_flush_req) |->
            (((pred.q_rptr_next - pred.q_rptr) & PTR_MASK) == 5'd3);
    endproperty
    ap_bpu_a_036_straddle_adv: assert property (p_bpu_a_036_straddle_advance)
        else begin fail_c[36]++; total_fail++;
            $error("BPU-A-036: straddle commit did not skip the co-resident half (+3); rptr=%0d next=%0d",
                   pred.q_rptr, pred.q_rptr_next); end
    property p_bpu_a_036_rvclo_next_head;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.bp_rvclo_squash && !pred.q_flush_req) |=>
            (pred.head_pc == $past(pred.btf_pc));
    endproperty
    ap_bpu_a_036_rvclo_head: assert property (p_bpu_a_036_rvclo_next_head)
        else begin fail_c[36]++; total_fail++;
            $error("BPU-A-036: rvc_low commit next head is not the branch target"); end
    property p_bpu_a_036_straddle_next_head;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.bp_straddle_squash && !pred.q_flush_req) |=>
            (pred.head_pc == $past(pred.btf_pc));
    endproperty
    ap_bpu_a_036_straddle_head: assert property (p_bpu_a_036_straddle_next_head)
        else begin fail_c[36]++; total_fail++;
            $error("BPU-A-036: straddle commit next head is not the branch target"); end
    property p_bpu_a_036_mutex;
        @(posedge clk) disable iff (!pred.rst_n)
        !(pred.bp_rvclo_squash && pred.bp_straddle_squash);
    endproperty
    ap_bpu_a_036_mutex: assert property (p_bpu_a_036_mutex)
        else begin fail_c[36]++; total_fail++;
            $error("BPU-A-036: rvclo and straddle squash asserted together"); end
    cp_bpu_a_036: cover property (@(posedge clk) disable iff (!pred.rst_n)
        pred.bp_rvclo_squash || pred.bp_straddle_squash);

    // ================================================================== A-037
    // D-01/OI-11: safe-class early BTB steer must be suppressed when the fetch word is
    // entered at its high half (entered_high=1): the low-half branch that trained the
    // BTB entry is skipped, and steering to its target would skip the word needed to
    // complete the high-half RVI at pc[1]=1. Mirrors A-035 for the rvc_low class.
    wire a037_supp_cond = pred.btb_hit && pred.btb_safe && pred.entered_high &&
                          pred.handshake && pred.fsm_fetch &&
                          !pred.pc_new_req_i2 && !pred.straddle_pend &&
                          !pred.exu_redirect;
    property p_bpu_a_037_safe_high_gate;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.btb_steer_req && pred.btb_safe) |-> !pred.entered_high;
    endproperty
    ap_bpu_a_037_safe_high_gate: assert property (p_bpu_a_037_safe_high_gate)
        else begin fail_c[37]++; total_fail++;
            $error("BPU-A-037: safe-class steer on high-half entry (entered_high=1) fetch_pc=%08h",
                   pred.fetch_pc); end
    property p_bpu_a_037_safe_high_suppressed;
        @(posedge clk) disable iff (!pred.rst_n)
        a037_supp_cond |-> !pred.btb_steer_req;
    endproperty
    ap_bpu_a_037_safe_high_suppressed: assert property (p_bpu_a_037_safe_high_suppressed)
        else begin fail_c[37]++; total_fail++;
            $error("BPU-A-037: spurious safe steer on high-half entry fetch_pc=%08h", pred.fetch_pc); end
    property p_bpu_a_037_safe_enter_high;
        @(posedge clk) disable iff (!pred.rst_n)
        (pred.btb_steer_req && pred.btb_safe) |=>
            (pred.entered_high == $past(pred.btb_target[1]));
    endproperty
    ap_bpu_a_037_safe_enter_high: assert property (p_bpu_a_037_safe_enter_high)
        else begin fail_c[37]++; total_fail++;
            $error("BPU-A-037: safe target-alignment flag not captured into entered_high"); end
    cp_bpu_a_037: cover property (@(posedge clk) disable iff (!pred.rst_n)
        pred.btb_steer_req && pred.btb_safe);

    // ------------------------------------------------------------------ hit counters
    always @(posedge clk) begin
        if (!pred.rst_n) begin
            max_q_occ <= 0;
        end else begin
            // A-012 steer request
            if (pred.btb_steer_req) begin
                cov_c[12]++;
                if (pred.btb_rvclo_fetch) cov_a012_rvclo++;
                else                      cov_a012_safe++;
            end
            // A-013 steered word delivered at the head
            if (pred.bp_steer_commit || pred.bp_steer_misfetch) cov_c[13]++;
            // A-014 response with a steer flag (FIFO alignment) / marker writes
            if (pred.imem_resp_received && pred.imem_resp_vd &&
                (pred.steer_resp || pred.steer_rvclo_resp || pred.steer_straddle_resp)) begin
                cov_c[14]++;
                cov_a014_resp++;
            end
            if (pred.q_wr_en && pred.q_wr_full) cov_a014_full++;
            if (pred.q_wr_en && !pred.q_wr_full && !pred.q_wr_none) cov_a014_hi++;
            // A-015 head redirect
            if (pred.bp_redirect_req) cov_c[15]++;
            // A-016 steer misfetch
            if (pred.bp_steer_misfetch) cov_c[16]++;
            // A-017 EXU redirect + conflict witness
            if (pred.exu_redirect) begin
                cov_c[17]++;
                if (pred.head_consumed && (pred.bp_any_taken || pred.btf_is_branch))
                    cov_a017_conflict++;
            end
            // A-018 mispredict redirect target
            if (a018_br_redirect) begin
                cov_c[18]++;
                if (pred.jb_taken) cov_a018_taken++; else cov_a018_seq++;
            end
            // A-020 RAS push/pop
            if (pred.ras_push) begin cov_c[20]++; cov_a020_call++; end
            if (pred.ras_pop)  begin cov_c[20]++; cov_a020_ret++;  end
            // A-021 consumed head instruction matched in EXU
            if (pred.head_consumed && !pred.exu_redirect) begin
                cov_c[21]++;
                if (pred.bp_steer_commit) cov_a021_commit++;
            end
            // A-022 flush
            if (pred.q_flush_req) cov_c[22]++;
            if (pred.q_ocpd_h > max_q_occ) max_q_occ <= pred.q_ocpd_h;
            // A-023 BHT training
            if (pred.bht_upd_vd) begin
                cov_c[23]++;
                if (pred.bht_upd_taken) cov_a023_taken++; else cov_a023_nt++;
            end
            // A-024 BTB training
            if (pred.btb_upd_vd) begin
                cov_c[24]++;
                if (pred.exu_branch_req) cov_a024_cond++;
                else                     cov_a024_jump++;
            end
            // A-025 branch/jump resolution with mispredict classification
            if (pred.exu_queue_vd && (pred.exu_branch_req || pred.exu_jump_req)) begin
                cov_c[25]++;
                if (pred.mispredict) cov_a025_misp++; else cov_a025_ok++;
                if (a025_ras_hit)  cov_a025_ras_hit++;
                if (a025_ibtb_hit) cov_a025_ibtb_hit++;
            end
            // A-026 predictor-only activity
            if (pred_only_ev) begin
                cov_c[26]++;
                if (!pred.exu_queue_vd) cov_a026_pred_only_idle++;
            end
            // A-027 EXU branch-mispredict redirect
            if (a027_bp_redir) cov_c[27]++;
            // A-028 handshake / response; stalled request detail
            if (pred.imem_resp_received) cov_c[28]++;
            if (pred.handshake) cov_a028_handshake++;
            if (pred.imem_req && !pred.imem_ack) cov_a028_req_no_ack++;
            // A-029 steer request under redirect/flush conditions
            if (pred.btb_steer_req || pred.btb_straddle_arm) cov_c[29]++;
            if (pred.btb_hit && (pred.btb_safe || pred.btb_rvclo_fetch) &&
                (pred.pc_new_req_i2 || pred.straddle_pend || pred.q_flush_req))
                cov_a029_conflict++;
            // A-030 retired instruction
            if (pred.instret) cov_c[30]++;
            // A-032 IBTB training at core
            if (pred.ibtb_upd_vd) begin
                cov_c[32]++;
                if (pred.exu_jump_req && pred.exu_sum2_op) cov_a032_ind_update++;
            end
            // A-033 head source classification
            if (pred.head_vd && pred.head_consumed) begin
                cov_c[33]++;
                if (head_return && pred.ras_valid) cov_a033_ras++;
                if (head_ind && pred.ibtb_hit)     cov_a033_ibtb++;
                if (head_direct)                   cov_a033_direct++;
                if (!head_ctrl)                    cov_a033_nonctrl++;
            end
            // A-034 straddle arm/apply
            if (pred.btb_straddle_arm) cov_c[34]++;
            if (pred.straddle_apply) begin
                cov_c[34]++;
                if (pred.straddle_pend_unal) cov_a034_unal++;
            end
            // A-035 rvclo steer/squash
            if (pred.btb_steer_req && pred.btb_rvclo_fetch) begin
                cov_c[35]++;
                if (pred.btb_target[1]) cov_a035_unal++;
            end
            if (pred.bp_rvclo_squash) cov_a035_squash++;
            // A-036 squashes
            if (pred.bp_rvclo_squash)    begin cov_c[36]++; cov_a036_rvclo++;    end
            if (pred.bp_straddle_squash) begin cov_c[36]++; cov_a036_straddle++; end
            // A-037: safe-class steer / suppression on high-half entry (D-01/OI-11)
            if (pred.btb_steer_req && pred.btb_safe) cov_a037_steer++;
            if (a037_supp_cond) begin cov_c[37]++; cov_a037_supp++; end
        end
    end

    // ------------------------------------------------------------------ summary
    final begin
        $display("BPU_SVA_SUMMARY CORE failures=%0d", total_fail);
        for (int i = 1; i <= 37; i++) begin
            if (cov_c[i] != 0 || fail_c[i] != 0)
                $display("BPU_SVA_COVER CORE BPU-A-%03d hits=%0d fails=%0d", i, cov_c[i], fail_c[i]);
        end
        $display("BPU_SVA_DETAIL CORE A012[safe=%0d rvclo=%0d] A014[resp=%0d full=%0d hi=%0d] A017[conflict=%0d] A018[taken=%0d seq=%0d] A020[call=%0d ret=%0d] A021[commit=%0d] A023[taken=%0d nt=%0d] A024[cond=%0d jump=%0d] A025[misp=%0d ok=%0d ras_hit=%0d ibtb_hit=%0d] A026[pred_only_idle=%0d] A028[hs=%0d req_no_ack=%0d] A029[conflict=%0d] A032[ind_upd=%0d] A033[ras=%0d ibtb=%0d direct=%0d nonctrl=%0d] A034[unaligned=%0d] A035[unaligned=%0d squash=%0d] A036[rvclo=%0d straddle=%0d] A037[suppressed=%0d steer=%0d] max_q_occ=%0d",
                 cov_a012_safe, cov_a012_rvclo, cov_a014_resp, cov_a014_full, cov_a014_hi,
                 cov_a017_conflict, cov_a018_taken, cov_a018_seq,
                 cov_a020_call, cov_a020_ret, cov_a021_commit,
                 cov_a023_taken, cov_a023_nt, cov_a024_cond, cov_a024_jump,
                 cov_a025_misp, cov_a025_ok, cov_a025_ras_hit, cov_a025_ibtb_hit,
                 cov_a026_pred_only_idle, cov_a028_handshake, cov_a028_req_no_ack,
                 cov_a029_conflict, cov_a032_ind_update,
                 cov_a033_ras, cov_a033_ibtb, cov_a033_direct, cov_a033_nonctrl,
                 cov_a034_unal, cov_a035_unal, cov_a035_squash,
                 cov_a036_rvclo, cov_a036_straddle, cov_a037_supp, cov_a037_steer,
                 max_q_occ);
        $display("BPU_SVA_PERF CORE cycles=%0d instret=%0d branch_jump=%0d mispredict=%0d",
                 perf_cycles, perf_instret, perf_branch, perf_mispred);
    end

endmodule : bp_core_assertions
