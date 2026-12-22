// bp_pred_pkg.sv - general predictor harness at core level.
//
// RM-01 is advanced ONLY by independently-derived events:
//   * training: derived from the EXU retire state (instret, retired instruction class,
//     resolved taken/target, carried BHT index, RVC/alignment) and compared with the DUT
//     training pulses/fields before the model is updated;
//   * RAS: push/pop/link derived from the head instruction class, head_consumed and the
//     architectural redirect, using the model's own pre-edge RAS state for the pop gate;
// Queries (BTF/N/BHT/BTB/IBTB/RAS), combined head prediction, fetch steer request and the
// steer-outcome/redirect equations are then compared against RM-01 on every edge, using
// observed queue/steer context only as the IFU boundary context.
`include "uvm_macros.svh"
package bp_pred_pkg;
    import uvm_pkg::*;
    import bp_ref_pkg::*;
    import bp_cov_pkg::*;

    class bp_pred_monitor extends uvm_component;
        `uvm_component_utils(bp_pred_monitor)
        virtual pred_if vif;
        bp_ref_model    m;
        bp_cfg          cfg;
        bp_pred_cov     cov;
        int unsigned    n_checks, n_err, n_cycles;
        int unsigned    n_train_bht, n_train_btb, n_train_ibtb, n_ras_events;

        function new(string name, uvm_component parent); super.new(name, parent); endfunction

        function void build_phase(uvm_phase phase);
            if (!uvm_config_db #(virtual pred_if)::get(this, "", "pred_vif", vif))
                `uvm_fatal("BP_PRED", "no pred_vif in config_db")
            if (!uvm_config_db #(bp_cfg)::get(this, "", "bp_cfg", cfg)) cfg = new();
            m = new();
            m.configure(cfg);
            cov = new(cfg);
            `uvm_info("BP_PRED", $sformatf("predictor monitor: %s", cfg.sprint()), UVM_LOW)
        endfunction

        function void chk(bit cond, string msg);
            n_checks++;
            if (!cond) begin
                n_err++;
                if (n_err <= 20) `uvm_error("BP_PRED", msg)
            end
        endfunction

        task run_phase(uvm_phase phase);
            // Captured pre-edge values (what the DUT samples on the coming posedge).
            // Kеpt 4-state (logic) so X/Z on any sampled field is caught by === compares.
            logic        c_rst;
            // DUT training outputs into the IFU
            logic        c_bht_upd, c_bht_taken;
            logic [31:0] c_bht_idx;
            logic        c_btb_upd, c_btb_safe, c_btb_cond, c_btb_rvclo;
            logic [31:0] c_btb_pc, c_btb_target;
            logic        c_ibtb_upd;
            logic [31:0] c_ibtb_pc, c_ibtb_target;
            // DUT RAS outputs
            logic        c_ras_push, c_ras_pop;
            logic [31:0] c_ras_link;
            // Head-side RAS context (expected push/pop/link)
            logic        c_head_consumed, c_head_rvc, c_exu_redir;
            logic [31:0] c_head_instr, c_head_pc;
            // EXU retire state (independent training oracle)
            logic        c_instret;
            logic        c_fencei;      // D-02/OI-13: FENCE.I retires (exu_queue_vd & fencei_req)
            logic [31:0] c_exu_pc, c_jb_new_pc, c_exu_bp_index;
            logic        c_branch_req, c_jump_req, c_sum2_op, c_exu_rvc, c_jb_taken;
            forever begin
                @(negedge vif.clk);
                c_rst          = vif.rst_n;
                c_bht_upd      = vif.bht_upd_vd;
                c_bht_idx      = vif.bht_upd_index;
                c_bht_taken    = vif.bht_upd_taken;
                c_btb_upd      = vif.btb_upd_vd;
                c_btb_pc       = vif.btb_upd_pc;
                c_btb_target   = vif.btb_upd_target;
                c_btb_safe     = vif.btb_upd_safe;
                c_btb_cond     = vif.btb_upd_is_cond;
                c_btb_rvclo    = vif.btb_upd_rvclo;
                c_ibtb_upd     = vif.ibtb_upd_vd;
                c_ibtb_pc      = vif.ibtb_upd_pc;
                c_ibtb_target  = vif.ibtb_upd_target;
                c_ras_push     = vif.ras_push;
                c_ras_pop      = vif.ras_pop;
                c_ras_link     = vif.ras_link;
                c_head_consumed= vif.head_consumed;
                c_head_rvc     = vif.head_rvc;
                c_exu_redir    = vif.exu_redirect;
                c_head_instr   = vif.head_instr;
                c_head_pc      = vif.head_pc;
                c_instret      = vif.instret;
                c_fencei       = vif.exu_queue_vd & vif.exu_fencei;
                c_exu_pc       = vif.exu_pc;
                c_jb_new_pc    = vif.jb_new_pc;
                c_exu_bp_index = vif.exu_bp_index;
                c_branch_req   = vif.exu_branch_req;
                c_jump_req     = vif.exu_jump_req;
                c_sum2_op      = vif.exu_sum2_op;
                c_exu_rvc      = vif.exu_instr_rvc;
                c_jb_taken     = vif.jb_taken;

                // Event-qualified functional coverage sampling on the pre-edge view
                // (RM-01 still holds the pre-update state here).
                cov.sample_cycle(vif, m);

                @(posedge vif.clk); #1;
                n_cycles++;

                // ------------------------------------------------------------
                // 1. Independently derive training / RAS events and advance RM-01
                // ------------------------------------------------------------
                if (c_rst !== 1'b1) begin
                    m.reset();
                end else if (vif.rst_n !== 1'b1) begin
                    // Mid-run reset asserted asynchronously after the negedge capture:
                    // the DUT outputs are already cleared, but keep RM-01 intact so that
                    // cov.sample_cycle at the next negedge still sees the pre-reset state
                    // (CG-11 state_before). Skip training/compare for this edge; RM-01 is
                    // reset on the next posedge (c_rst=0).
                    continue;
                end else begin
                    bit          e_bht_vd, e_bht_taken;
                    bit [31:0]   e_bht_idx;
                    bit          e_btb_vd, e_btb_safe, e_btb_cond, e_btb_rvclo;
                    bit [31:0]   e_btb_pc, e_btb_target;
                    bit          e_ibtb_vd;
                    bit [31:0]   e_ibtb_pc, e_ibtb_target;
                    bit          e_push, e_pop;
                    bit [31:0]   e_link;
                    bp_ref_model::ctrl_class_t ctrl;
                    bit [31:0]   bht_mask;

                    bht_mask = bp_ref_model::mask_w(cfg.bht_w);

                    // Retired instruction state must be known whenever instret is high.
                    if (c_instret === 1'b1)
                        chk(!$isunknown({c_exu_pc, c_jb_new_pc, c_jb_taken, c_branch_req,
                                         c_jump_req, c_sum2_op, c_exu_rvc}),
                            "EXU retire fields are X/Z while instret=1");

                    // Configuration-aware RM-01: a structure compiled out of the RTL
                    // (bp_cfg.en_* = 0, set from the SCR1_BP* macros in tb_top) has no
                    // training/prediction channel and stays empty in the model; its
                    // checks are skipped and the DUT probe is tied to 0 in tb_top.
                    e_bht_vd = 1'b0; e_btb_vd = 1'b0; e_ibtb_vd = 1'b0;
                    e_push = 1'b0; e_pop = 1'b0; e_link = 32'h0;

                    // Expected BHT training: retired conditional branch, at PC[IDX:1].
                    if (cfg.en_dynamic) begin
                        e_bht_vd    = (c_instret === 1'b1) && (c_branch_req === 1'b1);
                        e_bht_idx   = (c_exu_pc >> 1) & bht_mask;
                        e_bht_taken = (c_jb_taken === 1'b1);
                        chk(c_bht_upd === e_bht_vd,
                            $sformatf("BHT train pulse: dut=%b exp=%b instret=%b branch=%b pc=%08h", c_bht_upd, e_bht_vd, c_instret, c_branch_req, c_exu_pc));
                        if (e_bht_vd) begin
                            chk(c_bht_idx === e_bht_idx,
                                $sformatf("BHT train index: dut=%0d exp=%0d pc=%08h", c_bht_idx, e_bht_idx, c_exu_pc));
                            chk(c_bht_taken === e_bht_taken,
                                $sformatf("BHT train taken: dut=%b exp=%b pc=%08h", c_bht_taken, e_bht_taken, c_exu_pc));
                            chk((c_exu_bp_index & bht_mask) === e_bht_idx,
                                $sformatf("carried BHT index: dut=%0d exp=%0d pc=%08h", c_exu_bp_index & bht_mask, e_bht_idx, c_exu_pc));
                        end
                    end

                    // Expected BTB training: retired taken direct transfer only
                    // (conditional branch taken, or direct jump PC_IMM).
                    if (cfg.en_btb) begin
                        e_btb_vd     = (c_instret === 1'b1) && (c_jb_taken === 1'b1)
                                    && ((c_branch_req === 1'b1) ||
                                        ((c_jump_req === 1'b1) && (c_sum2_op === 1'b0)));
                        e_btb_pc     = c_exu_pc;
                        e_btb_target = c_jb_new_pc;
                        e_btb_safe   = ~(c_exu_pc[1] ^ c_exu_rvc);
                        e_btb_cond   = (c_branch_req === 1'b1);
                        e_btb_rvclo  = (c_exu_rvc === 1'b1) && ~c_exu_pc[1];
                        chk(c_btb_upd === e_btb_vd,
                            $sformatf("BTB train pulse: dut=%b exp=%b instret=%b taken=%b branch=%b jump=%b sum2=%b pc=%08h",
                                      c_btb_upd, e_btb_vd, c_instret, c_jb_taken, c_branch_req, c_jump_req, c_sum2_op, c_exu_pc));
                        if (e_btb_vd) begin
                            chk(c_btb_pc === e_btb_pc,
                                $sformatf("BTB train pc: dut=%08h exp=%08h", c_btb_pc, e_btb_pc));
                            chk(c_btb_target === e_btb_target,
                                $sformatf("BTB train target: dut=%08h exp=%08h", c_btb_target, e_btb_target));
                            chk(c_btb_safe === e_btb_safe,
                                $sformatf("BTB train safe: dut=%b exp=%b pc=%08h rvc=%b", c_btb_safe, e_btb_safe, c_exu_pc, c_exu_rvc));
                            chk(c_btb_cond === e_btb_cond,
                                $sformatf("BTB train is_cond: dut=%b exp=%b", c_btb_cond, e_btb_cond));
                            chk(c_btb_rvclo === e_btb_rvclo,
                                $sformatf("BTB train rvclo: dut=%b exp=%b pc=%08h rvc=%b", c_btb_rvclo, e_btb_rvclo, c_exu_pc, c_exu_rvc));
                        end
                    end

                    // Expected IBTB training: retired indirect transfer (REG_IMM).
                    if (cfg.en_ibtb) begin
                        e_ibtb_vd     = (c_instret === 1'b1) && (c_jump_req === 1'b1) && (c_sum2_op === 1'b1);
                        e_ibtb_pc     = c_exu_pc;
                        e_ibtb_target = c_jb_new_pc;
                        chk(c_ibtb_upd === e_ibtb_vd,
                            $sformatf("IBTB train pulse: dut=%b exp=%b instret=%b jump=%b sum2=%b pc=%08h",
                                      c_ibtb_upd, e_ibtb_vd, c_instret, c_jump_req, c_sum2_op, c_exu_pc));
                        if (e_ibtb_vd) begin
                            chk(c_ibtb_pc === e_ibtb_pc,
                                $sformatf("IBTB train pc: dut=%08h exp=%08h", c_ibtb_pc, e_ibtb_pc));
                            chk(c_ibtb_target === e_ibtb_target,
                                $sformatf("IBTB train target: dut=%08h exp=%08h", c_ibtb_target, e_ibtb_target));
                        end
                    end

                    // Expected RAS: call/return decoded from the head instruction, gated by
                    // head_consumed and the architectural redirect (not by DUT push/pop).
                    if (cfg.en_ras) begin
                        ctrl = m.classify(c_head_instr);
                        e_push = ctrl.is_call   && (c_head_consumed === 1'b1) && (c_exu_redir !== 1'b1);
                        e_pop  = ctrl.is_return && m.ras_valid[0]
                               && (c_head_consumed === 1'b1) && (c_exu_redir !== 1'b1);
                        e_link = c_head_pc + ((c_head_rvc === 1'b1) ? 32'd2 : 32'd4);
                        chk(c_ras_push === e_push,
                            $sformatf("RAS push: dut=%b exp=%b instr=%08h consumed=%b exu_redir=%b",
                                      c_ras_push, e_push, c_head_instr, c_head_consumed, c_exu_redir));
                        chk(c_ras_pop === e_pop,
                            $sformatf("RAS pop: dut=%b exp=%b instr=%08h consumed=%b exu_redir=%b",
                                      c_ras_pop, e_pop, c_head_instr, c_head_consumed, c_exu_redir));
                        if (e_push || e_pop)
                            chk(c_ras_link === e_link,
                                $sformatf("RAS link: dut=%08h exp=%08h pc=%08h rvc=%b", c_ras_link, e_link, c_head_pc, c_head_rvc));
                    end

                    if (e_bht_vd)  begin m.bht_update(e_bht_idx, e_bht_taken); n_train_bht++; end
                    if (e_btb_vd)  begin m.btb_update(e_btb_pc, e_btb_target, e_btb_safe, e_btb_cond, e_btb_rvclo); n_train_btb++; end
                    if (e_ibtb_vd) begin m.ibtb_update(e_ibtb_pc, e_ibtb_target); n_train_ibtb++; end
                    // D-02/OI-13: FENCE.I invalidates the BTB in the DUT at this edge
                    // (flush wins over a same-cycle write; FENCE.I itself never trains).
                    if (c_fencei === 1'b1) m.btb_flush();
                    if (e_push || e_pop) n_ras_events++;
                    m.ras_update(1'b0, e_push, e_pop, e_link);
                end

                // ------------------------------------------------------------
                // 2. Compare post-edge combinational predictor outputs with RM-01
                // ------------------------------------------------------------
                begin
                    bit        ev, et;
                    bit        eh, es, ec, er;
                    bit [31:0] etgt, ebidx;
                    bit        eih;
                    bit [31:0] eitgt;
                    bp_ref_model::btf_result_t eres;
                    bp_ref_model::ctrl_class_t cc;
                    bit        btf_vd;
                    bit        e_ras_pred, e_ibtb_pred, e_any_taken, e_steer, e_redir, e_dir_ok;
                    bit [31:0] e_any_target;
                    bit        e_ends_word, e_rvclo_pos, e_straddle_pos, e_steer_hit, e_commit, e_misfetch;

                    // Core control context must be known after reset.
                    if (c_rst === 1'b1)
                        chk(!$isunknown({vif.head_pc, vif.head_rvc, vif.head_vd, vif.head_err,
                                         vif.head_consumed, vif.exu_redirect, vif.handshake,
                                         vif.fsm_fetch, vif.pc_new_req_i2, vif.straddle_pend,
                                         vif.entered_high}),
                            "core predictor control context has X/Z");

                    // BHT head read at the head PC (index = PC[BHT_IDX_W:1])
                    // (skipped and treated as untrained when SCR1_BP_DYNAMIC is off,
                    // matching the static-BTFN RTL and the tied-off probe).
                    ev = 1'b0; et = 1'b0;
                    if (cfg.en_dynamic) begin
                        m.bht_read(vif.head_pc >> 1, ev, et);
                        chk(vif.bht_valid === ev, $sformatf("BHT head valid: dut=%b exp=%b pc=%08h", vif.bht_valid, ev, vif.head_pc));
                        if (ev) chk(vif.bht_taken === et, $sformatf("BHT head taken: dut=%b exp=%b pc=%08h", vif.bht_taken, et, vif.head_pc));
                    end

                    // BTFN outputs (vd = head valid and no imem error; BHT head read feeds it)
                    btf_vd = vif.head_vd & ~vif.head_err;
                    eres = m.btfn_eval(vif.head_instr, vif.head_pc, btf_vd, ev, et);
                    chk(vif.btf_taken === eres.taken, $sformatf("BTFN taken: dut=%b exp=%b instr=%08h pc=%08h", vif.btf_taken, eres.taken, vif.head_instr, vif.head_pc));
                    chk(vif.btf_pc === eres.target, $sformatf("BTFN target: dut=%08h exp=%08h", vif.btf_pc, eres.target));
                    chk(vif.btf_is_branch === eres.is_branch, $sformatf("BTFN is_branch: dut=%b exp=%b", vif.btf_is_branch, eres.is_branch));

                    // BTB fetch query at the fetch address (only when SCR1_BP_BTB is on)
                    eh = 1'b0; etgt = 32'h0; es = 1'b0; ec = 1'b0; er = 1'b0; ebidx = 32'h0;
                    if (cfg.en_btb) begin
                        m.btb_read(vif.fetch_pc, eh, etgt, es, ec, er, ebidx);
                        chk(vif.btb_hit === eh, $sformatf("BTB fetch hit: dut=%b exp=%b fetch_pc=%08h", vif.btb_hit, eh, vif.fetch_pc));
                        if (eh) begin
                            chk(vif.btb_target === etgt, $sformatf("BTB fetch target: dut=%08h exp=%08h", vif.btb_target, etgt));
                            chk(vif.btb_safe === es, $sformatf("BTB safe: dut=%b exp=%b", vif.btb_safe, es));
                            chk(vif.btb_is_cond === ec, $sformatf("BTB is_cond: dut=%b exp=%b", vif.btb_is_cond, ec));
                            chk(vif.btb_rvclo === er, $sformatf("BTB rvclo: dut=%b exp=%b", vif.btb_rvclo, er));
                            chk(vif.btb_bht_index === ebidx, $sformatf("BTB bht_index: dut=%0d exp=%0d", vif.btb_bht_index, ebidx));
                            // fetch-side BHT read at the BTB-stored index
                            if (cfg.en_dynamic) begin
                                m.bht_read(ebidx, ev, et);
                                chk(vif.bht_valid2 === ev, $sformatf("BHT fetch valid: dut=%b exp=%b idx=%0d", vif.bht_valid2, ev, ebidx));
                                if (ev) chk(vif.bht_taken2 === et, $sformatf("BHT fetch taken: dut=%b exp=%b idx=%0d", vif.bht_taken2, et, ebidx));
                            end
                        end
                    end

                    // IBTB head query (only when SCR1_BP_IBTB is on)
                    eih = 1'b0; eitgt = 32'h0;
                    if (cfg.en_ibtb) begin
                        m.ibtb_read(vif.head_pc, eih, eitgt);
                        chk(vif.ibtb_hit === eih, $sformatf("IBTB head hit: dut=%b exp=%b pc=%08h", vif.ibtb_hit, eih, vif.head_pc));
                        if (eih) chk(vif.ibtb_target === eitgt, $sformatf("IBTB head target: dut=%08h exp=%08h", vif.ibtb_target, eitgt));
                    end

                    // RAS top (only when SCR1_BP_RAS_EN is on)
                    if (cfg.en_ras) begin
                        chk(vif.ras_valid === m.ras_valid[0], $sformatf("RAS valid: dut=%b exp=%b", vif.ras_valid, m.ras_valid[0]));
                        if (m.ras_valid[0]) chk(vif.ras_top === m.ras_ra[0], $sformatf("RAS top: dut=%08h exp=%08h", vif.ras_top, m.ras_ra[0]));
                    end

                    // combined head prediction (BTFN | RAS | IBTB), source priority RAS > IBTB > BTFN
                    cc = m.classify(vif.head_instr);
                    e_ras_pred  = (cc.is_return === 1'b1) && m.ras_valid[0];
                    e_ibtb_pred = (cc.is_ind === 1'b1) && eih;
                    e_any_taken = eres.taken || e_ras_pred || e_ibtb_pred;
                    e_any_target = e_ras_pred ? m.ras_ra[0] : (e_ibtb_pred ? eitgt : eres.target);
                    chk(vif.bp_any_taken === e_any_taken, $sformatf("head any_taken: dut=%b exp=%b instr=%08h pc=%08h", vif.bp_any_taken, e_any_taken, vif.head_instr, vif.head_pc));
                    chk(vif.bp_any_target === e_any_target, $sformatf("head any_target: dut=%08h exp=%08h instr=%08h pc=%08h", vif.bp_any_target, e_any_target, vif.head_instr, vif.head_pc));

                    // fetch steer request: BTB hit & steerable class & direction gate & fetch handshake
                    if (eh) begin
                        e_dir_ok = (!ec) || (ev && et);
                        // rvc_low steer is gated by SCR1_BP_RVCLO in the RTL; without it
                        // only the safe class can steer (see IFU btb_steerable).
                        // D-01/OI-11: BOTH steerable classes (safe and rvc_low) are gated
                        // by the fetch-side entry alignment: when the word is entered at
                        // its high half, its low-half branch is skipped, so a BTB entry
                        // trained by that low-half branch must not steer the next fetch.
                        e_steer  = (es || (cfg.en_rvclo && er)) && !vif.entered_high && e_dir_ok
                                 && (vif.handshake === 1'b1) && (vif.fsm_fetch === 1'b1)
                                 && (vif.pc_new_req_i2 !== 1'b1) && (vif.straddle_pend !== 1'b1);
                    end else begin
                        e_steer = 1'b0;
                    end
                    chk(vif.btb_steer_req === e_steer, $sformatf("fetch steer_req: dut=%b exp=%b hit=%b fetch_pc=%08h entered_high=%b", vif.btb_steer_req, e_steer, eh, vif.fetch_pc, vif.entered_high));

                    // Steer outcome is derived from the IFU queue/steer context and the
                    // RM-01 BTFN decision, NOT from the DUT steer_commit/misfetch flags.
                    e_ends_word   = ~(vif.head_pc[1] ^ vif.head_rvc);
                    e_rvclo_pos   = cfg.en_rvclo && (vif.q_steered_rvclo_head === 1'b1) && (vif.head_rvc === 1'b1) && !vif.head_pc[1];
                    e_straddle_pos= cfg.en_rviun && (vif.q_steered_straddle_head === 1'b1) && (vif.head_rvc === 1'b0) && vif.head_pc[1];
                    e_steer_hit   = (((vif.q_steered_head === 1'b1) && e_ends_word) || e_rvclo_pos || e_straddle_pos)
                                  && eres.is_branch && (vif.head_consumed === 1'b1);
                    e_commit      = e_steer_hit && eres.taken;
                    e_misfetch    = e_steer_hit && !eres.taken;
                    chk(vif.bp_rvclo_pos === e_rvclo_pos, $sformatf("bp_rvclo_pos: dut=%b exp=%b pc=%08h rvc=%b", vif.bp_rvclo_pos, e_rvclo_pos, vif.head_pc, vif.head_rvc));
                    chk(vif.bp_straddle_pos === e_straddle_pos, $sformatf("bp_straddle_pos: dut=%b exp=%b pc=%08h rvc=%b", vif.bp_straddle_pos, e_straddle_pos, vif.head_pc, vif.head_rvc));
                    chk(vif.bp_steer_commit === e_commit,
                        $sformatf("steer_commit: dut=%b exp=%b hit=%b taken=%b pc=%08h", vif.bp_steer_commit, e_commit, e_steer_hit, eres.taken, vif.head_pc));
                    chk(vif.bp_steer_misfetch === e_misfetch,
                        $sformatf("steer_misfetch: dut=%b exp=%b hit=%b taken=%b pc=%08h", vif.bp_steer_misfetch, e_misfetch, e_steer_hit, eres.taken, vif.head_pc));
                    chk(!(vif.bp_steer_commit && vif.bp_steer_misfetch), "steer_commit and steer_misfetch are mutually exclusive");

                    // Head redirect equation, using the independent commit/misfetch.
                    // With SCR1_BPRED_EN off the RTL gates bp_redirect_req to 0.
                    if (!cfg.en_bpred)
                        e_redir = 1'b0;
                    else
                        e_redir = (vif.head_consumed === 1'b1) && (vif.exu_redirect !== 1'b1)
                                && ((e_any_taken && !e_commit) || e_misfetch);
                    chk(vif.bp_redirect_req === e_redir,
                        $sformatf("head redirect_req: dut=%b exp=%b any_taken=%b commit=%b misfetch=%b", vif.bp_redirect_req, e_redir, e_any_taken, e_commit, e_misfetch));
                end
            end
        endtask

        function void report_phase(uvm_phase phase);
            `uvm_info("BP_PRED", $sformatf("%0d cycles, %0d checks, %0d mismatches (events: BHT=%0d BTB=%0d IBTB=%0d RAS=%0d)",
                      n_cycles, n_checks, n_err, n_train_bht, n_train_btb, n_train_ibtb, n_ras_events), UVM_LOW)
            if (n_checks == 0) `uvm_error("BP_PRED", "predictor monitor executed no checks")
            cov.report();
        endfunction
    endclass
endpackage
