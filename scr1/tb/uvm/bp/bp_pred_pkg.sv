// bp_pred_pkg.sv - general predictor harness at core level: RM-01 state/query checks and
// predictor event observation. The predictor state is advanced only by observed training
// and RAS events; queries (BTF/N/BHT/BTB/IBTB/RAS) are compared against RM-01 each cycle.
`include "uvm_macros.svh"
package bp_pred_pkg;
    import uvm_pkg::*;
    import bp_ref_pkg::*;

    class bp_pred_monitor extends uvm_component;
        `uvm_component_utils(bp_pred_monitor)
        virtual pred_if vif;
        bp_ref_model    m;
        bp_cfg          cfg;
        int unsigned    n_checks, n_err, n_cycles;

        function new(string name, uvm_component parent); super.new(name, parent); endfunction

        function void build_phase(uvm_phase phase);
            if (!uvm_config_db #(virtual pred_if)::get(this, "", "pred_vif", vif))
                `uvm_fatal("BP_PRED", "no pred_vif in config_db")
            if (!uvm_config_db #(bp_cfg)::get(this, "", "bp_cfg", cfg)) cfg = new();
            m = new();
            m.configure(cfg);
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
            // captured pre-edge inputs (values the DUT samples on the coming posedge)
            bit        c_rst;
            bit        c_bht_upd, c_bht_taken;
            bit [31:0] c_bht_idx;
            bit        c_btb_upd, c_btb_safe, c_btb_cond, c_btb_rvclo;
            bit [31:0] c_btb_pc, c_btb_target;
            bit        c_ibtb_upd;
            bit [31:0] c_ibtb_pc, c_ibtb_target;
            bit        c_ras_push, c_ras_pop;
            bit [31:0] c_ras_link;
            forever begin
                @(negedge vif.clk);
                c_rst        = vif.rst_n;
                c_bht_upd    = vif.bht_upd_vd;
                c_bht_idx    = vif.bht_upd_index;
                c_bht_taken  = vif.bht_upd_taken;
                c_btb_upd    = vif.btb_upd_vd;
                c_btb_pc     = vif.btb_upd_pc;
                c_btb_target = vif.btb_upd_target;
                c_btb_safe   = vif.btb_upd_safe;
                c_btb_cond   = vif.btb_upd_is_cond;
                c_btb_rvclo  = vif.btb_upd_rvclo;
                c_ibtb_upd   = vif.ibtb_upd_vd;
                c_ibtb_pc    = vif.ibtb_upd_pc;
                c_ibtb_target= vif.ibtb_upd_target;
                c_ras_push   = vif.ras_push;
                c_ras_pop    = vif.ras_pop;
                c_ras_link   = vif.ras_link;

                @(posedge vif.clk); #1;
                n_cycles++;

                // 1. advance the reference model with what the DUT sampled on this edge
                if (!c_rst) begin
                    m.reset();
                end else begin
                    if (c_bht_upd)  m.bht_update(c_bht_idx, c_bht_taken);
                    if (c_btb_upd)  m.btb_update(c_btb_pc, c_btb_target, c_btb_safe, c_btb_cond, c_btb_rvclo);
                    if (c_ibtb_upd) m.ibtb_update(c_ibtb_pc, c_ibtb_target);
                    m.ras_update(1'b0, c_ras_push, c_ras_pop, c_ras_link);
                end

                // 2. compare the post-edge combinational predictor outputs with RM-01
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

                    // BHT head read at the head PC
                    m.bht_read({1'b0, vif.head_pc[31:1]}, ev, et);
                    chk(vif.bht_valid === ev, $sformatf("BHT head valid: dut=%b exp=%b pc=%08h", vif.bht_valid, ev, vif.head_pc));
                    if (ev) chk(vif.bht_taken === et, $sformatf("BHT head taken: dut=%b exp=%b pc=%08h", vif.bht_taken, et, vif.head_pc));

                    // BTFN outputs (vd = head valid and no imem error; BHT head read feeds it)
                    btf_vd = vif.head_vd & ~vif.head_err;
                    eres = m.btfn_eval(vif.head_instr, vif.head_pc, btf_vd, ev, et);
                    chk(vif.btf_taken === eres.taken, $sformatf("BTFN taken: dut=%b exp=%b instr=%08h pc=%08h", vif.btf_taken, eres.taken, vif.head_instr, vif.head_pc));
                    chk(vif.btf_pc === eres.target, $sformatf("BTFN target: dut=%08h exp=%08h", vif.btf_pc, eres.target));
                    chk(vif.btf_is_branch === eres.is_branch, $sformatf("BTFN is_branch: dut=%b exp=%b", vif.btf_is_branch, eres.is_branch));

                    // BTB fetch query at the fetch address
                    m.btb_read(vif.fetch_pc, eh, etgt, es, ec, er, ebidx);
                    chk(vif.btb_hit === eh, $sformatf("BTB fetch hit: dut=%b exp=%b fetch_pc=%08h", vif.btb_hit, eh, vif.fetch_pc));
                    if (eh) begin
                        chk(vif.btb_target === etgt, $sformatf("BTB fetch target: dut=%08h exp=%08h", vif.btb_target, etgt));
                        chk(vif.btb_safe === es, $sformatf("BTB safe: dut=%b exp=%b", vif.btb_safe, es));
                        chk(vif.btb_is_cond === ec, $sformatf("BTB is_cond: dut=%b exp=%b", vif.btb_is_cond, ec));
                        chk(vif.btb_rvclo === er, $sformatf("BTB rvclo: dut=%b exp=%b", vif.btb_rvclo, er));
                        chk(vif.btb_bht_index === ebidx, $sformatf("BTB bht_index: dut=%0d exp=%0d", vif.btb_bht_index, ebidx));
                        // fetch-side BHT read at the BTB-stored index
                        m.bht_read(ebidx, ev, et);
                        chk(vif.bht_valid2 === ev, $sformatf("BHT fetch valid: dut=%b exp=%b idx=%0d", vif.bht_valid2, ev, ebidx));
                        if (ev) chk(vif.bht_taken2 === et, $sformatf("BHT fetch taken: dut=%b exp=%b idx=%0d", vif.bht_taken2, et, ebidx));
                    end

                    // IBTB head query
                    m.ibtb_read(vif.head_pc, eih, eitgt);
                    chk(vif.ibtb_hit === eih, $sformatf("IBTB head hit: dut=%b exp=%b pc=%08h", vif.ibtb_hit, eih, vif.head_pc));
                    if (eih) chk(vif.ibtb_target === eitgt, $sformatf("IBTB head target: dut=%08h exp=%08h", vif.ibtb_target, eitgt));

                    // RAS top
                    chk(vif.ras_valid === m.ras_valid[0], $sformatf("RAS valid: dut=%b exp=%b", vif.ras_valid, m.ras_valid[0]));
                    if (m.ras_valid[0]) chk(vif.ras_top === m.ras_ra[0], $sformatf("RAS top: dut=%08h exp=%08h", vif.ras_top, m.ras_ra[0]));

                    // combined head prediction (BTFN | RAS | IBTB), source priority RAS > IBTB > BTFN
                    cc = m.classify(vif.head_instr);
                    e_ras_pred  = cc.is_return && m.ras_valid[0];
                    e_ibtb_pred = cc.is_ind && eih;
                    e_any_taken = eres.taken || e_ras_pred || e_ibtb_pred;
                    e_any_target = e_ras_pred ? m.ras_ra[0] : (e_ibtb_pred ? eitgt : eres.target);
                    chk(vif.bp_any_taken === e_any_taken, $sformatf("head any_taken: dut=%b exp=%b instr=%08h pc=%08h", vif.bp_any_taken, e_any_taken, vif.head_instr, vif.head_pc));
                    chk(vif.bp_any_target === e_any_target, $sformatf("head any_target: dut=%08h exp=%08h instr=%08h pc=%08h", vif.bp_any_target, e_any_target, vif.head_instr, vif.head_pc));

                    // fetch steer request: BTB hit & steerable class & direction gate & fetch handshake
                    if (eh) begin
                        e_dir_ok = (!ec) || (ev && et);
                        e_steer  = (es || (er && !vif.entered_high)) && e_dir_ok
                                 && vif.handshake && vif.fsm_fetch && !vif.pc_new_req_i2 && !vif.straddle_pend;
                    end else begin
                        e_steer = 1'b0;
                    end
                    chk(vif.btb_steer_req === e_steer, $sformatf("fetch steer_req: dut=%b exp=%b hit=%b fetch_pc=%08h entered_high=%b", vif.btb_steer_req, e_steer, eh, vif.fetch_pc, vif.entered_high));

                    // steer outcome invariants and redirect equation
                    chk(!(vif.bp_steer_commit && vif.bp_steer_misfetch), "steer_commit and steer_misfetch are mutually exclusive");
                    if (vif.bp_steer_commit)
                        chk(eres.taken && vif.head_consumed && eres.is_branch,
                            $sformatf("steer_commit requires consumed taken branch (taken=%b consumed=%b is_branch=%b)", eres.taken, vif.head_consumed, eres.is_branch));
                    if (vif.bp_steer_misfetch)
                        chk(!eres.taken && vif.head_consumed && eres.is_branch,
                            $sformatf("steer_misfetch requires consumed not-taken branch (taken=%b consumed=%b is_branch=%b)", eres.taken, vif.head_consumed, eres.is_branch));
                    e_redir = vif.head_consumed && !vif.exu_redirect
                            && ((e_any_taken && !vif.bp_steer_commit) || vif.bp_steer_misfetch);
                    chk(vif.bp_redirect_req === e_redir, $sformatf("head redirect_req: dut=%b exp=%b any_taken=%b steer_commit=%b steer_misfetch=%b", vif.bp_redirect_req, e_redir, e_any_taken, vif.bp_steer_commit, vif.bp_steer_misfetch));
                end
            end
        endtask

        function void report_phase(uvm_phase phase);
            `uvm_info("BP_PRED", $sformatf("%0d cycles, %0d checks, %0d mismatches", n_cycles, n_checks, n_err), UVM_LOW)
            if (n_checks == 0) `uvm_error("BP_PRED", "predictor monitor executed no checks")
        endfunction
    endclass
endpackage
