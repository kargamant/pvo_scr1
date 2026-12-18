// x4_core_hook.svh - C29 / CFG-14 / TP-057 core-level 4-state X-injection + X-monitor hook.
//
// This file is NOT compiled into the default core UVM build.  scr1/sim/run_x4.sh copies
// scr1/tb/uvm/core/tb_top.sv to /tmp/x4_uvm/tb_top_x4.sv, inserts
//   `include "x4_core_hook.svh"
// immediately before the final `endmodule`, and compiles only that /tmp copy.  The
// repository tb_top.sv and all RTL under scr1/src are untouched.
//
// Injection (+X_INJECT, opt-in; default off):
//   At posedge+1ns (after the EXU/RTL flops settle, before the UVM monitor captures at
//   negedge) drive X onto the gated training payloads whenever their valid qualifier is 0:
//     * BHT  : exu2ifu_bp_upd_index / exu2ifu_bp_upd_taken      when exu2ifu_bp_upd_vd == 0
//     * BTB  : exu2ifu_bp_btb_upd_{pc,target,safe,is_cond,rvclo} when *_btb_upd_vd == 0
//     * IBTB : exu2ifu_bp_ibtb_upd_{pc,target}                  when *_ibtb_upd_vd == 0
//     * RAS  : IFU ras_link (RAS data input)                    when ras_push == 0 && ras_pop == 0
//   When the qualifier is 1 the forced value is released, so the underlying RTL value
//   settles before the next negedge capture and the next posedge sample: every valid
//   train/push uses clean data, and no legal stimulus is perturbed.  The BTB/IBTB data
//   arrays themselves are intentionally unreset in the RTL, so in 4-state xsim their
//   uninitialised entries already carry X; the monitor counts those gated X reads as
//   well (benign because hit = valid & tag-match and valid is reset to 0).
//
// X monitor (always active in the run_x4 build, with or without +X_INJECT):
//   Every negedge after reset release it checks that no X/Z reaches predictor control
//   outputs, valid-qualified payloads, fetch/redirect control, or the architectural
//   retire stream (rip_vif when valid), and counts gated-benign X observations
//   (BTB/IBTB payload while hit=0, BTFN target while head invalid).  Summary:
//     X4_MONITOR cycles=... xchecks=... xfail=0 inj[...] gated_x[...]
//   run_x4.sh fails on xfail != 0 (in addition to BPU_SVA failures / UVM errors).

    bit x4_inject = 1'b0;
    initial x4_inject = $test$plusargs("X_INJECT");

    int unsigned x4_inj_bht = 0, x4_inj_btb = 0, x4_inj_ibtb = 0, x4_inj_ras = 0;
    int unsigned x4_inj_cycles = 0;
    int unsigned x4_checks = 0, x4_fails = 0, x4_cycles = 0;
    int unsigned x4_gated_btb_x = 0, x4_gated_ibtb_x = 0, x4_gated_btf_x = 0;

`define X4_PIPE i_top.i_core_top.i_pipe_top

    // ------------------------------------------------------------------ injection
    // Force the *leaf-module input port nets* (BHT/BTB/IBTB/RAS) rather than the
    // pipeline-level logic variables: xsim retains a forced variable value on release
    // until the next procedural driver event, which would corrupt the first valid
    // train after a vd=0 cycle.  Input port nets immediately regain their parent
    // driver when released, and the RM probes (tapped at the IFU ports) stay clean.
    always @(posedge clk) begin
        #1;
        if (x4_inject) begin
            bit any_inj;
            any_inj = 1'b0;
            // BHT update payload (leaf input nets)
            if (`PIFU.i_bht.bht_upd_vd_i === 1'b0) begin
                force `PIFU.i_bht.bht_upd_index_i = 'x;
                force `PIFU.i_bht.bht_upd_taken_i = 'x;
                if ($isunknown({`PIFU.i_bht.bht_upd_index_i, `PIFU.i_bht.bht_upd_taken_i}))
                    x4_inj_bht++;
                any_inj = 1'b1;
            end else begin
                release `PIFU.i_bht.bht_upd_index_i;
                release `PIFU.i_bht.bht_upd_taken_i;
            end
            // BTB update payload
            if (`PIFU.i_btb.btb_upd_vd_i === 1'b0) begin
                force `PIFU.i_btb.btb_upd_pc_i = 'x;
                force `PIFU.i_btb.btb_upd_target_i = 'x;
                force `PIFU.i_btb.btb_upd_safe_i = 'x;
                force `PIFU.i_btb.btb_upd_is_cond_i = 'x;
                force `PIFU.i_btb.btb_upd_rvclo_i = 'x;
                if ($isunknown({`PIFU.i_btb.btb_upd_pc_i, `PIFU.i_btb.btb_upd_target_i,
                                `PIFU.i_btb.btb_upd_safe_i, `PIFU.i_btb.btb_upd_is_cond_i,
                                `PIFU.i_btb.btb_upd_rvclo_i}))
                    x4_inj_btb++;
                any_inj = 1'b1;
            end else begin
                release `PIFU.i_btb.btb_upd_pc_i;
                release `PIFU.i_btb.btb_upd_target_i;
                release `PIFU.i_btb.btb_upd_safe_i;
                release `PIFU.i_btb.btb_upd_is_cond_i;
                release `PIFU.i_btb.btb_upd_rvclo_i;
            end
            // IBTB update payload
            if (`PIFU.i_ibtb.ibtb_upd_vd_i === 1'b0) begin
                force `PIFU.i_ibtb.ibtb_upd_pc_i = 'x;
                force `PIFU.i_ibtb.ibtb_upd_target_i = 'x;
                if ($isunknown({`PIFU.i_ibtb.ibtb_upd_pc_i, `PIFU.i_ibtb.ibtb_upd_target_i}))
                    x4_inj_ibtb++;
                any_inj = 1'b1;
            end else begin
                release `PIFU.i_ibtb.ibtb_upd_pc_i;
                release `PIFU.i_ibtb.ibtb_upd_target_i;
            end
            // RAS data input: only when push=0 (pop ignores the data input)
            if (`PIFU.i_ras.ras_push_i === 1'b0) begin
                force `PIFU.i_ras.ras_data_i = 'x;
                if ($isunknown(`PIFU.i_ras.ras_data_i)) x4_inj_ras++;
                any_inj = 1'b1;
            end else begin
                release `PIFU.i_ras.ras_data_i;
            end
            if (any_inj) x4_inj_cycles++;
        end
    end

    // ------------------------------------------------------------------ monitor
    function automatic void x4_chk(input bit ok, input string msg);
        x4_checks++;
        if (!ok) begin
            x4_fails++;
            if (x4_fails <= 20) $error("X4_MONITOR: %s (t=%0t)", msg, $time);
        end
    endfunction

    always @(negedge clk) begin
        if (pred_vif.rst_n === 1'b1) begin
            x4_cycles++;
            // predictor control / head context (must be known on every enabled cycle)
            x4_chk(!$isunknown({pred_vif.head_pc, pred_vif.head_vd, pred_vif.head_consumed,
                                pred_vif.head_err, pred_vif.head_rvc, pred_vif.head_rdy}),
                   "head context X/Z");
            x4_chk(!$isunknown({pred_vif.handshake, pred_vif.fsm_fetch, pred_vif.pc_new_req_i2,
                                pred_vif.straddle_pend, pred_vif.entered_high,
                                pred_vif.bp_redirect_req, pred_vif.bp_steer_commit,
                                pred_vif.bp_steer_misfetch, pred_vif.bp_any_taken,
                                pred_vif.bp_any_target}),
                   "IFU predictor control X/Z");
            x4_chk(!$isunknown({pred_vif.fetch_pc, pred_vif.imem_req}),
                   "fetch PC / imem_req X/Z");
            if (pred_vif.imem_req === 1'b1)
                x4_chk(!$isunknown(pred_vif.imem_addr), "imem_addr X/Z while imem_req=1");
            // predictor flags and valid-qualified payloads
            // NOTE: bht_valid2/bht_taken2 (BTB fetch-side BHT read) are indexed by the
            // unreset BTB bht_index payload, so they are legitimately X while BTB misses
            // (gated benign); they are checked only on a BTB hit below.
            x4_chk(!$isunknown({pred_vif.btf_taken, pred_vif.btf_is_branch,
                                pred_vif.bht_valid, pred_vif.bht_taken,
                                pred_vif.btb_hit, pred_vif.ibtb_hit,
                                pred_vif.ras_valid, pred_vif.btb_steer_req}),
                   "predictor flags X/Z");
            if (pred_vif.head_vd === 1'b1 && pred_vif.head_err !== 1'b1)
                x4_chk(!$isunknown({pred_vif.head_instr, pred_vif.btf_pc}),
                       "valid head instr/BTFN target X/Z");
            if (pred_vif.btb_hit === 1'b1)
                x4_chk(!$isunknown({pred_vif.btb_target, pred_vif.btb_safe,
                                    pred_vif.btb_is_cond, pred_vif.btb_rvclo,
                                    pred_vif.btb_bht_index,
                                    pred_vif.bht_valid2, pred_vif.bht_taken2}),
                       "BTB hit payload / fetch-side BHT read X/Z");
            if (pred_vif.ibtb_hit === 1'b1)
                x4_chk(!$isunknown(pred_vif.ibtb_target), "IBTB hit target X/Z");
            if (pred_vif.ras_valid === 1'b1)
                x4_chk(!$isunknown(pred_vif.ras_top), "RAS top X/Z");
            if (pred_vif.bht_valid === 1'b1)
                x4_chk(!$isunknown(pred_vif.bht_taken), "BHT taken X/Z");
            if (pred_vif.bht_valid2 === 1'b1)
                x4_chk(!$isunknown(pred_vif.bht_taken2), "BHT fetch taken X/Z");
            // EXU redirect / retire / architectural retire-stream outputs
            x4_chk(!$isunknown({pred_vif.exu_redirect, pred_vif.instret, pred_vif.rvfi_valid,
                                pred_vif.exu_queue_vd}),
                   "EXU control / retire flags X/Z");
            if (pred_vif.exu_redirect === 1'b1)
                x4_chk(!$isunknown(pred_vif.exu_redirect_pc), "EXU redirect PC X/Z");
            if (pred_vif.instret === 1'b1)
                x4_chk(!$isunknown({pred_vif.exu_pc, pred_vif.jb_new_pc, pred_vif.jb_taken,
                                    pred_vif.mispredict, pred_vif.exu_bp_index,
                                    pred_vif.exu_branch_req, pred_vif.exu_jump_req,
                                    pred_vif.exu_sum2_op, pred_vif.exu_instr_rvc}),
                       "EXU retired fields X/Z");
            if (rip_vif.valid === 1'b1)
                x4_chk(!$isunknown({rip_vif.pc, rip_vif.pc_next, rip_vif.rd_addr,
                                    rip_vif.rd_wdata, rip_vif.trap}),
                       "architectural retire stream (RVFI) X/Z");
            // gated-benign X counters (payload observed while its qualifier is 0)
            if (pred_vif.btb_hit === 1'b0 &&
                $isunknown({pred_vif.btb_target, pred_vif.btb_safe, pred_vif.btb_is_cond,
                            pred_vif.btb_rvclo, pred_vif.btb_bht_index}))
                x4_gated_btb_x++;
            if (pred_vif.ibtb_hit === 1'b0 && $isunknown(pred_vif.ibtb_target))
                x4_gated_ibtb_x++;
            if (pred_vif.head_vd !== 1'b1 && $isunknown(pred_vif.btf_pc))
                x4_gated_btf_x++;
        end
    end

    final begin
        $display("X4_MONITOR cycles=%0d xchecks=%0d xfail=%0d inject=%0d inj_cycles=%0d inj[bht=%0d btb=%0d ibtb=%0d ras=%0d] gated_x[btb=%0d ibtb=%0d btf=%0d]",
                 x4_cycles, x4_checks, x4_fails, x4_inject, x4_inj_cycles,
                 x4_inj_bht, x4_inj_btb, x4_inj_ibtb, x4_inj_ras,
                 x4_gated_btb_x, x4_gated_ibtb_x, x4_gated_btf_x);
    end
