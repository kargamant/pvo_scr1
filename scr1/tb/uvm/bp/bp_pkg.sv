// bp_pkg.sv - L1 block-level UVM environment for the SCR1 branch predictor.
//
// Structure: driver applies one stimulus cycle per sequence item; monitor samples the
// interface every cycle; scoreboard compares the DUT against the RM-01 behavioural
// reference model (bp_ref_pkg); coverage collects the skeleton functional bins.
`include "uvm_macros.svh"
`include "scr1_arch_description.svh"
package bp_pkg;
    import uvm_pkg::*;
    import bp_ref_pkg::*;

    //---------------------------------------------------------------- cycle item
    class bp_cycle extends uvm_sequence_item;
        `uvm_object_utils(bp_cycle)
        // stimulus (inputs)
        bit        rst_n;
        bit [31:0] bht_rindex, bht_rindex2, bht_upd_index;
        bit        bht_upd_vd, bht_upd_taken;
        bit [31:0] btb_query_pc, btb_upd_pc, btb_upd_target;
        bit        btb_upd_vd, btb_upd_safe, btb_upd_is_cond, btb_upd_rvclo;
        bit [31:0] ibtb_query_pc, ibtb_upd_pc, ibtb_upd_target;
        bit        ibtb_upd_vd;
        bit        ras_flush, ras_push, ras_pop;
        bit [31:0] ras_data_i;
        bit [31:0] btf_instr, btf_pc;
        bit        btf_vd, btf_bht_valid, btf_bht_taken;

        // observed outputs: 4-state so X/Z from the DUT is preserved and compared
        logic        bht_valid_o, bht_taken_o, bht_valid2_o, bht_taken2_o;
        logic        btb_hit_o, btb_safe_o, btb_is_cond_o, btb_rvclo_o;
        logic [31:0] btb_target_o;
        logic [31:0] btb_bht_index_o;
        logic        ibtb_hit_o;
        logic [31:0] ibtb_target_o;
        logic        ras_valid_o;
        logic [31:0] ras_data_o;
        logic        btf_predict_taken_o, btf_is_branch_o;
        logic [31:0] btf_predict_pc_o;

        function new(string name = "bp_cycle"); super.new(name); endfunction
    endclass

    //---------------------------------------------------------------- coverage
    class bp_coverage extends uvm_subscriber #(bp_cycle);
        `uvm_component_utils(bp_coverage)
        int unsigned n_samples;
        covergroup cg_bp_ops;
            option.per_instance = 1;
            cp_bht_upd:  coverpoint tr.bht_upd_vd  { bins off = {0}; bins on = {1}; }
            cp_btb_upd:  coverpoint tr.btb_upd_vd  { bins off = {0}; bins on = {1}; }
            cp_ibtb_upd: coverpoint tr.ibtb_upd_vd { bins off = {0}; bins on = {1}; }
            cp_ras_op:   coverpoint {tr.ras_flush, tr.ras_push, tr.ras_pop} {
                bins none = {3'b000}; bins push = {3'b010}; bins pop = {3'b001};
                bins push_pop = {3'b011}; bins flush = {3'b100};
            }
            cp_btb_hit:   coverpoint tr.btb_hit_o  { bins miss = {0}; bins hit = {1}; }
            cp_ibtb_hit:  coverpoint tr.ibtb_hit_o { bins miss = {0}; bins hit = {1}; }
            cp_bht_valid: coverpoint tr.bht_valid_o { bins untrained = {0}; bins trained = {1}; }
            cp_ras_valid: coverpoint tr.ras_valid_o { bins empty = {0}; bins valid = {1}; }
            cp_btf_taken: coverpoint tr.btf_predict_taken_o { bins nt = {0}; bins taken = {1}; }
            cp_rst:       coverpoint tr.rst_n { bins low = {0}; bins high = {1}; }
        endgroup
        bp_cycle tr;

        function new(string name, uvm_component parent);
            super.new(name, parent);
            cg_bp_ops = new();
        endfunction
        function void write(bp_cycle t);
            tr = t;
            n_samples++;
            cg_bp_ops.sample();
        endfunction
        function void report_phase(uvm_phase phase);
            `uvm_info("BP/COV", $sformatf("skeleton coverage: %0.2f%% (%0d samples)",
                      cg_bp_ops.get_inst_coverage(), n_samples), UVM_LOW)
        endfunction
    endclass

    //---------------------------------------------------------------- monitor
    class bp_monitor extends uvm_monitor;
        `uvm_component_utils(bp_monitor)
        virtual bp_if vif;
        uvm_analysis_port #(bp_cycle) ap;
        function new(string name, uvm_component parent); super.new(name, parent); endfunction
        function void build_phase(uvm_phase phase);
            ap = new("ap", this);
            if (!uvm_config_db #(virtual bp_if)::get(this, "", "bp_vif", vif))
                `uvm_fatal("BP/MON", "no bp_vif in config_db")
        endfunction
        task run_phase(uvm_phase phase);
            bp_cycle t;
            forever begin
                @(posedge vif.clk);
                #1; // let sequential updates and combinational outputs settle
                t = bp_cycle::type_id::create("t");
                t.rst_n           = vif.rst_n;
                t.bht_rindex      = vif.bht_rindex;
                t.bht_rindex2     = vif.bht_rindex2;
                t.bht_upd_vd      = vif.bht_upd_vd;
                t.bht_upd_index   = vif.bht_upd_index;
                t.bht_upd_taken   = vif.bht_upd_taken;
                t.btb_query_pc    = vif.btb_query_pc;
                t.btb_upd_vd      = vif.btb_upd_vd;
                t.btb_upd_pc      = vif.btb_upd_pc;
                t.btb_upd_target  = vif.btb_upd_target;
                t.btb_upd_safe    = vif.btb_upd_safe;
                t.btb_upd_is_cond = vif.btb_upd_is_cond;
                t.btb_upd_rvclo   = vif.btb_upd_rvclo;
                t.ibtb_query_pc   = vif.ibtb_query_pc;
                t.ibtb_upd_vd     = vif.ibtb_upd_vd;
                t.ibtb_upd_pc     = vif.ibtb_upd_pc;
                t.ibtb_upd_target = vif.ibtb_upd_target;
                t.ras_flush       = vif.ras_flush;
                t.ras_push        = vif.ras_push;
                t.ras_pop         = vif.ras_pop;
                t.ras_data_i      = vif.ras_data_i;
                t.btf_instr       = vif.btf_instr;
                t.btf_pc          = vif.btf_pc;
                t.btf_vd          = vif.btf_vd;
                t.btf_bht_valid   = vif.btf_bht_valid;
                t.btf_bht_taken   = vif.btf_bht_taken;
                // observed outputs
                t.bht_valid_o     = vif.bht_valid;
                t.bht_taken_o     = vif.bht_taken;
                t.bht_valid2_o    = vif.bht_valid2;
                t.bht_taken2_o    = vif.bht_taken2;
                t.btb_hit_o       = vif.btb_hit;
                t.btb_target_o    = vif.btb_target;
                t.btb_safe_o      = vif.btb_safe;
                t.btb_is_cond_o   = vif.btb_is_cond;
                t.btb_rvclo_o     = vif.btb_rvclo;
                t.btb_bht_index_o = vif.btb_bht_index;
                t.ibtb_hit_o      = vif.ibtb_hit;
                t.ibtb_target_o   = vif.ibtb_target;
                t.ras_valid_o     = vif.ras_valid;
                t.ras_data_o      = vif.ras_data_o;
                t.btf_predict_taken_o = vif.btf_predict_taken;
                t.btf_predict_pc_o    = vif.btf_predict_pc;
                t.btf_is_branch_o     = vif.btf_is_branch;
                ap.write(t);
            end
        endtask
    endclass

    //---------------------------------------------------------------- scoreboard
    class bp_scoreboard extends uvm_subscriber #(bp_cycle);
        `uvm_component_utils(bp_scoreboard)
        bp_ref_model m;
        bp_cfg       cfg;
        virtual bp_state_if st_vif;
        int unsigned n_checks, n_err;

        function new(string name, uvm_component parent); super.new(name, parent); endfunction
        function void build_phase(uvm_phase phase);
            string mut_s;
            if (!uvm_config_db #(bp_cfg)::get(this, "", "bp_cfg", cfg)) cfg = new();
            if (!uvm_config_db #(virtual bp_state_if)::get(this, "", "bp_state_vif", st_vif))
                `uvm_fatal("BP/SB", "no bp_state_vif in config_db")
            m = new();
            m.configure(cfg);
            // Negative-control only (TP-064 / BPU-RISK-01 (g)): inject one fault into
            // RM-01 / its expected tables. Default (plusarg absent or none) = off.
            mut_s = "";
            if ($value$plusargs("BP_MODEL_MUTATE=%s", mut_s)) begin
                m.mut = bp_mut_parse(mut_s);
                if (m.mut == MUT_NONE && mut_s != "" && mut_s != "none" &&
                    mut_s != "off" && mut_s != "0")
                    `uvm_fatal("BP/SB", $sformatf("unknown +BP_MODEL_MUTATE=%s", mut_s))
                if (m.mut != MUT_NONE)
                    `uvm_info("BP/SB", $sformatf("NEGATIVE CONTROL: +BP_MODEL_MUTATE=%s (RM-01 fault injection enabled)", bp_mut_name(m.mut)), UVM_NONE)
            end
            `uvm_info("BP/SB", $sformatf("reference model: %s", cfg.sprint()), UVM_LOW)
        endfunction

        function void chk(bit cond, string msg);
            n_checks++;
            if (!cond) begin
                n_err++;
                if (n_err <= 20) `uvm_error("BP/SB", msg)
            end
        endfunction

        function void write(bp_cycle t);
            bit e_v, e_v2, e_t, e_t2;
            bit e_hit, e_safe, e_cond, e_rvclo;
            bit [31:0] e_target;
            bit [31:0] e_bidx;
            bit e_ihit;
            bit [31:0] e_itarget;
            bp_ref_model::btf_result_t er;

            // sequential state update at this clock edge
            if (!t.rst_n) begin
                m.reset();
            end else begin
                if (t.bht_upd_vd)
                    m.bht_update(t.bht_upd_index, t.bht_upd_taken);
                if (t.btb_upd_vd)
                    m.btb_update(t.btb_upd_pc, t.btb_upd_target, t.btb_upd_safe,
                                 t.btb_upd_is_cond, t.btb_upd_rvclo);
                if (t.ibtb_upd_vd)
                    m.ibtb_update(t.ibtb_upd_pc, t.ibtb_upd_target);
                m.ras_update(t.ras_flush, t.ras_push, t.ras_pop, t.ras_data_i);
            end

            // BHT read port 1
            m.bht_read(t.bht_rindex, e_v, e_t);
            chk(t.bht_valid_o === e_v, $sformatf("BHT valid: dut=%b exp=%b (idx=%0d)", t.bht_valid_o, e_v, t.bht_rindex));
            if (e_v) chk(t.bht_taken_o === e_t, $sformatf("BHT taken: dut=%b exp=%b (idx=%0d)", t.bht_taken_o, e_t, t.bht_rindex));
            // BHT read port 2
            m.bht_read(t.bht_rindex2, e_v2, e_t2);
            chk(t.bht_valid2_o === e_v2, $sformatf("BHT2 valid: dut=%b exp=%b (idx=%0d)", t.bht_valid2_o, e_v2, t.bht_rindex2));
            if (e_v2) chk(t.bht_taken2_o === e_t2, $sformatf("BHT2 taken: dut=%b exp=%b (idx=%0d)", t.bht_taken2_o, e_t2, t.bht_rindex2));

            // BTB query
            m.btb_read(t.btb_query_pc, e_hit, e_target, e_safe, e_cond, e_rvclo, e_bidx);
            chk(t.btb_hit_o === e_hit, $sformatf("BTB hit: dut=%b exp=%b (pc=%08h)", t.btb_hit_o, e_hit, t.btb_query_pc));
            if (e_hit) begin
                chk(t.btb_target_o === e_target, $sformatf("BTB target: dut=%08h exp=%08h", t.btb_target_o, e_target));
                chk(t.btb_safe_o === e_safe, $sformatf("BTB safe: dut=%b exp=%b", t.btb_safe_o, e_safe));
                chk(t.btb_is_cond_o === e_cond, $sformatf("BTB is_cond: dut=%b exp=%b", t.btb_is_cond_o, e_cond));
                chk(t.btb_rvclo_o === e_rvclo, $sformatf("BTB rvclo: dut=%b exp=%b", t.btb_rvclo_o, e_rvclo));
                chk(t.btb_bht_index_o === e_bidx, $sformatf("BTB bht_index: dut=%0d exp=%0d", t.btb_bht_index_o, e_bidx));
            end

            // IBTB query
            m.ibtb_read(t.ibtb_query_pc, e_ihit, e_itarget);
            chk(t.ibtb_hit_o === e_ihit, $sformatf("IBTB hit: dut=%b exp=%b (pc=%08h)", t.ibtb_hit_o, e_ihit, t.ibtb_query_pc));
            if (e_ihit) chk(t.ibtb_target_o === e_itarget, $sformatf("IBTB target: dut=%08h exp=%08h", t.ibtb_target_o, e_itarget));

            // RAS outputs
            chk(t.ras_valid_o === m.ras_valid[0], $sformatf("RAS valid: dut=%b exp=%b", t.ras_valid_o, m.ras_valid[0]));
            if (m.ras_valid[0]) chk(t.ras_data_o === m.ras_ra[0], $sformatf("RAS data: dut=%08h exp=%08h", t.ras_data_o, m.ras_ra[0]));

            // BTFN combinational prediction
            er = m.btfn_eval(t.btf_instr, t.btf_pc, t.btf_vd, t.btf_bht_valid, t.btf_bht_taken);
            chk(t.btf_predict_taken_o === er.taken, $sformatf("BTFN taken: dut=%b exp=%b (instr=%08h pc=%08h)", t.btf_predict_taken_o, er.taken, t.btf_instr, t.btf_pc));
            chk(t.btf_predict_pc_o === er.target, $sformatf("BTFN target: dut=%08h exp=%08h", t.btf_predict_pc_o, er.target));
            chk(t.btf_is_branch_o === er.is_branch, $sformatf("BTFN is_branch: dut=%b exp=%b", t.btf_is_branch_o, er.is_branch));
        endfunction

        // End-of-test full table compare (grey-box, all configured entries).
        // table_* negative controls corrupt the *expected* table copy used here only
        // (first valid entry's payload, or entry 0's valid bit if the table is empty);
        // the per-cycle model outputs and the model state itself are not changed, so
        // this measures table-compare sensitivity specifically.
        function void check_phase(uvm_phase phase);
            bit        exp_v;
            bit [1:0]  exp_sat;
            bit [31:0] exp_target;
            bit [31:0] exp_ra;
            int        bht_sel, btb_sel, ibtb_sel, ras_sel;
            bit        tab_bht, tab_btb, tab_ibtb, tab_ras;
            tab_bht  = (m.mut == MUT_TABLE_BHT);
            tab_btb  = (m.mut == MUT_TABLE_BTB);
            tab_ibtb = (m.mut == MUT_TABLE_IBTB);
            tab_ras  = (m.mut == MUT_TABLE_RAS);
            bht_sel = -1; btb_sel = -1; ibtb_sel = -1; ras_sel = -1;
            if (tab_bht)  for (int i = 0; i < cfg.bht_size; i++)  if (bht_sel  < 0 && m.bht_valid[i])  bht_sel  = i;
            if (tab_btb)  for (int i = 0; i < cfg.btb_size; i++)  if (btb_sel  < 0 && m.btb_valid[i])  btb_sel  = i;
            if (tab_ibtb) for (int i = 0; i < cfg.ibtb_size; i++) if (ibtb_sel < 0 && m.ibtb_valid[i]) ibtb_sel = i;
            if (tab_ras)  for (int i = 0; i < cfg.ras_depth; i++) if (ras_sel  < 0 && m.ras_valid[i])  ras_sel  = i;

            for (int i = 0; i < cfg.bht_size; i++) begin
                exp_v = m.bht_valid[i];
                exp_sat = m.bht_sat[i];
                if (tab_bht) begin
                    if (bht_sel >= 0 && i == bht_sel) begin
                        exp_sat = exp_sat ^ 2'b01; m.n_mut_hits++;
                    end else if (bht_sel < 0 && i == 0) begin
                        exp_v = ~exp_v; m.n_mut_hits++;
                    end
                end
                chk(st_vif.bht_valid[i] === exp_v, $sformatf("BHT state valid[%0d]: dut=%b exp=%b", i, st_vif.bht_valid[i], exp_v));
                chk(st_vif.bht_sat[i] === exp_sat, $sformatf("BHT state sat[%0d]: dut=%b exp=%b", i, st_vif.bht_sat[i], exp_sat));
            end
            for (int i = 0; i < cfg.btb_size; i++) begin
                exp_v = m.btb_valid[i];
                exp_target = m.btb_target[i];
                if (tab_btb) begin
                    if (btb_sel >= 0 && i == btb_sel) begin
                        exp_target = exp_target ^ 32'h0000_0004; m.n_mut_hits++;
                    end else if (btb_sel < 0 && i == 0) begin
                        exp_v = ~exp_v; m.n_mut_hits++;
                    end
                end
                chk(st_vif.btb_valid[i] === exp_v, $sformatf("BTB state valid[%0d]: dut=%b exp=%b", i, st_vif.btb_valid[i], exp_v));
                if (m.btb_valid[i]) begin
                    chk(st_vif.btb_tag[i] === m.btb_tag[i], $sformatf("BTB state tag[%0d]: dut=%08h exp=%08h", i, st_vif.btb_tag[i], m.btb_tag[i]));
                    chk(st_vif.btb_target[i] === exp_target, $sformatf("BTB state target[%0d]: dut=%08h exp=%08h", i, st_vif.btb_target[i], exp_target));
                    chk(st_vif.btb_safe[i] === m.btb_safe[i], $sformatf("BTB state safe[%0d]: dut=%b exp=%b", i, st_vif.btb_safe[i], m.btb_safe[i]));
                    chk(st_vif.btb_is_cond[i] === m.btb_is_cond[i], $sformatf("BTB state is_cond[%0d]: dut=%b exp=%b", i, st_vif.btb_is_cond[i], m.btb_is_cond[i]));
                    chk(st_vif.btb_rvclo[i] === m.btb_rvclo[i], $sformatf("BTB state rvclo[%0d]: dut=%b exp=%b", i, st_vif.btb_rvclo[i], m.btb_rvclo[i]));
                    chk(st_vif.btb_bht_index[i] === m.btb_bht_index[i], $sformatf("BTB state bht_index[%0d]: dut=%0d exp=%0d", i, st_vif.btb_bht_index[i], m.btb_bht_index[i]));
                end
            end
            for (int i = 0; i < cfg.ibtb_size; i++) begin
                exp_v = m.ibtb_valid[i];
                exp_target = m.ibtb_target[i];
                if (tab_ibtb) begin
                    if (ibtb_sel >= 0 && i == ibtb_sel) begin
                        exp_target = exp_target ^ 32'h0000_0004; m.n_mut_hits++;
                    end else if (ibtb_sel < 0 && i == 0) begin
                        exp_v = ~exp_v; m.n_mut_hits++;
                    end
                end
                chk(st_vif.ibtb_valid[i] === exp_v, $sformatf("IBTB state valid[%0d]: dut=%b exp=%b", i, st_vif.ibtb_valid[i], exp_v));
                if (m.ibtb_valid[i]) begin
                    chk(st_vif.ibtb_tag[i] === m.ibtb_tag[i], $sformatf("IBTB state tag[%0d]: dut=%08h exp=%08h", i, st_vif.ibtb_tag[i], m.ibtb_tag[i]));
                    chk(st_vif.ibtb_target[i] === exp_target, $sformatf("IBTB state target[%0d]: dut=%08h exp=%08h", i, st_vif.ibtb_target[i], exp_target));
                end
            end
            for (int i = 0; i < cfg.ras_depth; i++) begin
                exp_v = m.ras_valid[i];
                exp_ra = m.ras_ra[i];
                if (tab_ras) begin
                    if (ras_sel >= 0 && i == ras_sel) begin
                        exp_ra = exp_ra ^ 32'h0000_0004; m.n_mut_hits++;
                    end else if (ras_sel < 0 && i == 0) begin
                        exp_v = ~exp_v; m.n_mut_hits++;
                    end
                end
                chk(st_vif.ras_valid[i] === exp_v, $sformatf("RAS state valid[%0d]: dut=%b exp=%b", i, st_vif.ras_valid[i], exp_v));
                if (m.ras_valid[i]) chk(st_vif.ras_ra[i] === exp_ra, $sformatf("RAS state ra[%0d]: dut=%08h exp=%08h", i, st_vif.ras_ra[i], exp_ra));
            end
        endfunction

        function void report_phase(uvm_phase phase);
            `uvm_info("BP/SB", $sformatf("%0d checks, %0d mismatches (incl. end-of-test table compare); mutation=%s model_fault_hits=%0d", n_checks, n_err, bp_mut_name(m.mut), m.n_mut_hits), UVM_LOW)
        endfunction
    endclass

    //---------------------------------------------------------------- driver
    class bp_driver extends uvm_driver #(bp_cycle);
        `uvm_component_utils(bp_driver)
        virtual bp_if vif;
        function new(string name, uvm_component parent); super.new(name, parent); endfunction
        function void build_phase(uvm_phase phase);
            if (!uvm_config_db #(virtual bp_if)::get(this, "", "bp_vif", vif))
                `uvm_fatal("BP/DRV", "no bp_vif in config_db")
        endfunction
        task run_phase(uvm_phase phase);
            bp_cycle t;
            // deterministic time-0 defaults: reset active, all stimulus idle
            vif.rst_n        <= 1'b0;
            vif.bht_rindex   <= '0; vif.bht_rindex2 <= '0; vif.bht_upd_index <= '0;
            vif.bht_upd_vd   <= 1'b0; vif.bht_upd_taken <= 1'b0;
            vif.btb_query_pc <= '0; vif.btb_upd_vd <= 1'b0; vif.btb_upd_pc <= '0;
            vif.btb_upd_target <= '0; vif.btb_upd_safe <= 1'b0; vif.btb_upd_is_cond <= 1'b0;
            vif.btb_upd_rvclo <= 1'b0;
            vif.ibtb_query_pc <= '0; vif.ibtb_upd_vd <= 1'b0; vif.ibtb_upd_pc <= '0;
            vif.ibtb_upd_target <= '0;
            vif.ras_flush <= 1'b0; vif.ras_push <= 1'b0; vif.ras_pop <= 1'b0; vif.ras_data_i <= '0;
            vif.btf_instr <= '0; vif.btf_pc <= '0; vif.btf_vd <= 1'b0;
            vif.btf_bht_valid <= 1'b0; vif.btf_bht_taken <= 1'b0;
            forever begin
                seq_item_port.get_next_item(t);
                @(negedge vif.clk);
                vif.rst_n            <= t.rst_n;
                vif.bht_rindex       <= t.bht_rindex;
                vif.bht_rindex2      <= t.bht_rindex2;
                vif.bht_upd_vd       <= t.bht_upd_vd;
                vif.bht_upd_index    <= t.bht_upd_index;
                vif.bht_upd_taken    <= t.bht_upd_taken;
                vif.btb_query_pc     <= t.btb_query_pc;
                vif.btb_upd_vd       <= t.btb_upd_vd;
                vif.btb_upd_pc       <= t.btb_upd_pc;
                vif.btb_upd_target   <= t.btb_upd_target;
                vif.btb_upd_safe     <= t.btb_upd_safe;
                vif.btb_upd_is_cond  <= t.btb_upd_is_cond;
                vif.btb_upd_rvclo    <= t.btb_upd_rvclo;
                vif.ibtb_query_pc    <= t.ibtb_query_pc;
                vif.ibtb_upd_vd      <= t.ibtb_upd_vd;
                vif.ibtb_upd_pc      <= t.ibtb_upd_pc;
                vif.ibtb_upd_target  <= t.ibtb_upd_target;
                vif.ras_flush        <= t.ras_flush;
                vif.ras_push         <= t.ras_push;
                vif.ras_pop          <= t.ras_pop;
                vif.ras_data_i       <= t.ras_data_i;
                vif.btf_instr        <= t.btf_instr;
                vif.btf_pc           <= t.btf_pc;
                vif.btf_vd           <= t.btf_vd;
                vif.btf_bht_valid    <= t.btf_bht_valid;
                vif.btf_bht_taken    <= t.btf_bht_taken;
                seq_item_port.item_done();
            end
        endtask
    endclass

    //---------------------------------------------------------------- agent / env
    class bp_agent extends uvm_agent;
        `uvm_component_utils(bp_agent)
        uvm_sequencer #(bp_cycle) sqr;
        bp_driver drv;
        bp_monitor mon;
        function new(string name, uvm_component parent); super.new(name, parent); endfunction
        function void build_phase(uvm_phase phase);
            sqr = uvm_sequencer #(bp_cycle)::type_id::create("sqr", this);
            drv = bp_driver::type_id::create("drv", this);
            mon = bp_monitor::type_id::create("mon", this);
        endfunction
        function void connect_phase(uvm_phase phase);
            drv.seq_item_port.connect(sqr.seq_item_export);
        endfunction
    endclass

    class bp_env extends uvm_env;
        `uvm_component_utils(bp_env)
        bp_agent agt;
        bp_scoreboard sb;
        bp_coverage cov;
        function new(string name, uvm_component parent); super.new(name, parent); endfunction
        function void build_phase(uvm_phase phase);
            agt = bp_agent::type_id::create("agt", this);
            sb  = bp_scoreboard::type_id::create("sb", this);
            cov = bp_coverage::type_id::create("cov", this);
        endfunction
        function void connect_phase(uvm_phase phase);
            agt.mon.ap.connect(sb.analysis_export);
            agt.mon.ap.connect(cov.analysis_export);
        endfunction
    endclass

    //---------------------------------------------------------------- smoke sequence
    class bp_smoke_seq extends uvm_sequence #(bp_cycle);
        `uvm_object_utils(bp_smoke_seq)
        function new(string name = "bp_smoke_seq"); super.new(name); endfunction

        task body();
            bp_cycle t;
            // reset: 3 cycles low
            repeat (3) begin
                t = bp_cycle::type_id::create("t");
                start_item(t);
                t.rst_n = 1'b0;
                finish_item(t);
            end
            // idle after reset: BHT/BTB/IBTB/RAS outputs clean, no updates
            t = bp_cycle::type_id::create("t");
            start_item(t);
            t.rst_n = 1'b1;
            t.bht_rindex = '0; t.bht_rindex2 = '0;
            t.btb_query_pc = 32'h0000_0200;
            t.ibtb_query_pc = 32'h0000_0300;
            t.btf_instr = 32'h0080_006f; // jal x0, +8
            t.btf_pc = 32'h0000_0200; t.btf_vd = 1'b1;
            finish_item(t);

            // one fetch-like query: BTFN static JAL taken, BHT untrained, BTB/IBTB miss, RAS empty
            t = bp_cycle::type_id::create("t");
            start_item(t);
            t.rst_n = 1'b1;
            t.bht_rindex = 32'h100; t.bht_rindex2 = 32'h140;
            t.btb_query_pc = 32'h0000_0200;
            t.ibtb_query_pc = 32'h0000_0200;
            t.btf_instr = 32'h0080_006f; t.btf_pc = 32'h0000_0200; t.btf_vd = 1'b1;
            t.btf_bht_valid = 1'b0; t.btf_bht_taken = 1'b0;
            finish_item(t);

            // BHT warm start: first taken outcome -> weak taken; read in the same cycle
            t = bp_cycle::type_id::create("t");
            start_item(t);
            t.rst_n = 1'b1;
            t.bht_upd_vd = 1'b1; t.bht_upd_index = 32'h100; t.bht_upd_taken = 1'b1;
            t.bht_rindex = 32'h100; t.bht_rindex2 = 32'h100;
            t.btb_query_pc = 32'h0000_0200; t.ibtb_query_pc = 32'h0000_0200;
            t.btf_instr = 32'h0000_0463; t.btf_pc = 32'h0000_0200; t.btf_vd = 1'b1;
            t.btf_bht_valid = 1'b0; t.btf_bht_taken = 1'b0;
            finish_item(t);

            // BTB train + query: pc 0x200 -> target 0x208, safe, conditional, bht_index 0x100
            t = bp_cycle::type_id::create("t");
            start_item(t);
            t.rst_n = 1'b1;
            t.bht_rindex = 32'h100; t.bht_rindex2 = 32'h100;
            t.btb_upd_vd = 1'b1; t.btb_upd_pc = 32'h0000_0200;
            t.btb_upd_target = 32'h0000_0208; t.btb_upd_safe = 1'b1;
            t.btb_upd_is_cond = 1'b1; t.btb_upd_rvclo = 1'b0;
            t.btb_query_pc = 32'h0000_0200;
            t.ibtb_query_pc = 32'h0000_0300;
            t.btf_instr = 32'h0000_0463; t.btf_pc = 32'h0000_0200; t.btf_vd = 1'b1;
            t.btf_bht_valid = 1'b1; t.btf_bht_taken = 1'b1;
            finish_item(t);

            // IBTB train + query: pc 0x300 -> target 0x380
            t = bp_cycle::type_id::create("t");
            start_item(t);
            t.rst_n = 1'b1;
            t.ibtb_upd_vd = 1'b1; t.ibtb_upd_pc = 32'h0000_0300;
            t.ibtb_upd_target = 32'h0000_0380;
            t.ibtb_query_pc = 32'h0000_0300;
            t.btb_query_pc = 32'h0000_0400;
            finish_item(t);

            // RAS push 0xABC
            t = bp_cycle::type_id::create("t");
            start_item(t);
            t.rst_n = 1'b1;
            t.ras_push = 1'b1; t.ras_data_i = 32'h0000_0ABC;
            finish_item(t);

            // RAS top visible
            t = bp_cycle::type_id::create("t");
            start_item(t);
            t.rst_n = 1'b1;
            finish_item(t);

            // RAS pop -> empty
            t = bp_cycle::type_id::create("t");
            start_item(t);
            t.rst_n = 1'b1;
            t.ras_pop = 1'b1;
            finish_item(t);

            // idle one more cycle
            t = bp_cycle::type_id::create("t");
            start_item(t);
            t.rst_n = 1'b1;
            finish_item(t);
        endtask
    endclass

    //---------------------------------------------------------------- tests
    class bp_smoke extends uvm_test;
        `uvm_component_utils(bp_smoke)
        bp_env e;
        function new(string name, uvm_component parent); super.new(name, parent); endfunction
        function void build_phase(uvm_phase phase);
            e = bp_env::type_id::create("e", this);
        endfunction
        task run_phase(uvm_phase phase);
            bp_smoke_seq seq;
            phase.raise_objection(this);
            seq = bp_smoke_seq::type_id::create("seq");
            seq.start(e.agt.sqr);
            #100ns;
            phase.drop_objection(this);
        endtask

        function void report_phase(uvm_phase phase);
            if (e.sb.n_err == 0 && e.sb.n_checks > 0)
                `uvm_info("BP_SMOKE", $sformatf("PASS: %0d checks, 0 mismatches", e.sb.n_checks), UVM_NONE)
            else
                `uvm_error("BP_SMOKE", $sformatf("FAIL: %0d checks, %0d mismatches", e.sb.n_checks, e.sb.n_err))
        endfunction
    endclass
endpackage
