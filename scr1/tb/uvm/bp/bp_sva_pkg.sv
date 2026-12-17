// bp_sva_pkg.sv - assertion-directed L1 stimulus/reporting (BPU-A-xxx).
//
// Kept in a separate package so the original L1 environment (bp_pkg) is untouched.
// The sequence drives the same bp_if stimulus as bp_smoke and is checked by the same
// RM-01 scoreboard; it covers every L1 assertion scenario (BPU-A-001..011, A-019,
// A-031, A-032).  Run with UVM_TESTNAME=bp_sva_directed.
`include "uvm_macros.svh"
`include "scr1_arch_description.svh"
package bp_sva_pkg;
    import uvm_pkg::*;
    import bp_ref_pkg::*;
    import bp_pkg::*;

    class bp_sva_seq extends uvm_sequence #(bp_cycle);
        `uvm_object_utils(bp_sva_seq)
        function new(string name = "bp_sva_seq"); super.new(name); endfunction

        task automatic send(bp_cycle t);
            start_item(t);
            finish_item(t);
        endtask

        function automatic bp_cycle mk(string name = "t");
            bp_cycle t = bp_cycle::type_id::create(name);
            t.rst_n = 1'b1;
            return t;
        endfunction

        task body();
            bp_cycle t;
            // ---- reset
            t = mk("rst0"); t.rst_n = 1'b0; send(t);
            t = mk("rst1"); t.rst_n = 1'b0; send(t);
            t = mk("release"); send(t);                       // A-001/2/3 (first release)

            // ---- BHT: warm start taken + saturation at 11, sticky valid
            t = mk(); t.bht_upd_vd = 1; t.bht_upd_index = 32'h10; t.bht_upd_taken = 1;
            t.bht_rindex = 32'h10; t.bht_rindex2 = 32'h10; send(t);
            t = mk(); t.bht_rindex = 32'h10; t.bht_rindex2 = 32'h10; send(t); // read taken
            t = mk(); t.bht_upd_vd = 1; t.bht_upd_index = 32'h10; t.bht_upd_taken = 1;
            t.bht_rindex = 32'h10; t.bht_rindex2 = 32'h10; send(t);          // 10 -> 11
            t = mk(); t.bht_upd_vd = 1; t.bht_upd_index = 32'h10; t.bht_upd_taken = 1;
            t.bht_rindex = 32'h10; t.bht_rindex2 = 32'h10; send(t);          // 11 -> 11
            t = mk(); t.bht_rindex = 32'h10; t.bht_rindex2 = 32'h10; send(t);

            // ---- BHT: warm start not-taken + saturation at 00
            t = mk(); t.bht_upd_vd = 1; t.bht_upd_index = 32'h11; t.bht_upd_taken = 0;
            t.bht_rindex = 32'h11; t.bht_rindex2 = 32'h11; send(t);
            t = mk(); t.bht_rindex = 32'h11; t.bht_rindex2 = 32'h11; send(t); // read not-taken
            t = mk(); t.bht_upd_vd = 1; t.bht_upd_index = 32'h11; t.bht_upd_taken = 0;
            t.bht_rindex = 32'h11; t.bht_rindex2 = 32'h11; send(t);          // 01 -> 00
            t = mk(); t.bht_upd_vd = 1; t.bht_upd_index = 32'h11; t.bht_upd_taken = 0;
            t.bht_rindex = 32'h11; t.bht_rindex2 = 32'h11; send(t);          // 00 -> 00
            t = mk(); t.bht_rindex = 32'h11; t.bht_rindex2 = 32'h11; send(t);

            // ---- mid-test reset: clears BHT/BTB/IBTB/RAS state
            t = mk(); t.rst_n = 0; send(t);
            t = mk(); t.rst_n = 0; send(t);
            t = mk(); send(t);                                // A-001/2/3 again

            // ---- BTB: train/hit fields, tag-alias miss, word-granular query, overwrite
            t = mk(); t.btb_upd_vd = 1; t.btb_upd_pc = 32'h200; t.btb_upd_target = 32'h208;
            t.btb_upd_safe = 1; t.btb_upd_is_cond = 1; t.btb_upd_rvclo = 0;
            t.btb_query_pc = 32'h200; send(t);
            t = mk(); t.btb_query_pc = 32'h200; send(t);               // hit
            t = mk(); t.btb_upd_vd = 1; t.btb_upd_pc = 32'h210; t.btb_upd_target = 32'h21C;
            t.btb_upd_safe = 0; t.btb_upd_is_cond = 1; t.btb_upd_rvclo = 1;
            t.btb_query_pc = 32'h210; send(t);
            t = mk(); t.btb_query_pc = 32'h210; send(t);               // hit rvclo entry
            t = mk(); t.btb_query_pc = 32'h600; send(t);               // same index, tag miss
            t = mk(); t.btb_upd_vd = 1; t.btb_upd_pc = 32'h600; t.btb_upd_target = 32'h608;
            t.btb_upd_safe = 1; t.btb_upd_is_cond = 0; t.btb_upd_rvclo = 0;
            t.btb_query_pc = 32'h600; send(t);
            t = mk(); t.btb_query_pc = 32'h600; send(t);               // hit (replaced entry)
            t = mk(); t.btb_query_pc = 32'h200; send(t);               // evicted alias -> miss
            t = mk(); t.btb_query_pc = 32'h601; send(t);               // word-granular hit

            // ---- IBTB: halfword-granular hit/alias, tag miss, overwrite of same entry
            t = mk(); t.ibtb_upd_vd = 1; t.ibtb_upd_pc = 32'h300; t.ibtb_upd_target = 32'h380;
            t.ibtb_query_pc = 32'h300; send(t);
            t = mk(); t.ibtb_query_pc = 32'h300; send(t);              // hit
            t = mk(); t.ibtb_query_pc = 32'h301; send(t);              // odd halfword -> same entry
            t = mk(); t.ibtb_query_pc = 32'h302; send(t);              // next halfword -> miss
            t = mk(); t.ibtb_query_pc = 32'h380; send(t);              // same index, tag miss
            t = mk(); t.ibtb_upd_vd = 1; t.ibtb_upd_pc = 32'h301; t.ibtb_upd_target = 32'h390;
            t.ibtb_query_pc = 32'h301; send(t);
            t = mk(); t.ibtb_query_pc = 32'h301; send(t);              // hit new target
            t = mk(); t.ibtb_query_pc = 32'h300; send(t);              // same entry (bit0 ignored)

            // ---- RAS: push/overflow/push+pop/pop-to-empty/pop-on-empty/flush
            t = mk(); t.ras_push = 1; t.ras_data_i = 32'h111; send(t);
            t = mk(); t.ras_push = 1; t.ras_data_i = 32'h222; send(t);
            t = mk(); send(t);                                         // top = 0x222
            t = mk(); t.ras_push = 1; t.ras_data_i = 32'h333; send(t);
            t = mk(); t.ras_push = 1; t.ras_data_i = 32'h444; send(t);
            t = mk(); t.ras_push = 1; t.ras_data_i = 32'h555; send(t); // overflow: drops 0x111
            t = mk(); send(t);                                         // top = 0x555
            t = mk(); t.ras_push = 1; t.ras_pop = 1; t.ras_data_i = 32'h666; send(t);
            t = mk(); send(t);                                         // top = 0x666
            t = mk(); t.ras_pop = 1; send(t);                          // top = 0x444
            t = mk(); send(t);
            t = mk(); t.ras_pop = 1; send(t);                          // top = 0x333
            t = mk(); t.ras_pop = 1; send(t);                          // top = 0x222
            t = mk(); t.ras_pop = 1; send(t);                          // empty
            t = mk(); t.ras_pop = 1; send(t);                          // pop on empty
            t = mk(); t.ras_push = 1; t.ras_data_i = 32'h777; send(t);
            t = mk(); t.ras_flush = 1; t.ras_push = 1; t.ras_data_i = 32'h888; send(t);
            t = mk(); send(t);                                         // stack cleared

            // ---- final reset: trained-state clear + release
            t = mk(); t.rst_n = 0; send(t);
            t = mk(); t.rst_n = 0; send(t);
            t = mk(); send(t);
            t = mk(); send(t);                                         // benign idle tail
        endtask
    endclass

    class bp_sva_directed extends uvm_test;
        `uvm_component_utils(bp_sva_directed)
        bp_env e;
        function new(string name, uvm_component parent); super.new(name, parent); endfunction
        function void build_phase(uvm_phase phase);
            e = bp_env::type_id::create("e", this);
        endfunction
        task run_phase(uvm_phase phase);
            bp_sva_seq seq;
            phase.raise_objection(this);
            seq = bp_sva_seq::type_id::create("seq");
            seq.start(e.agt.sqr);
            #100ns;
            phase.drop_objection(this);
        endtask
        function void report_phase(uvm_phase phase);
            if (e.sb.n_err == 0 && e.sb.n_checks > 0)
                `uvm_info("BP_SVA_DIRECTED", $sformatf("PASS: %0d checks, 0 mismatches", e.sb.n_checks), UVM_NONE)
            else
                `uvm_error("BP_SVA_DIRECTED", $sformatf("FAIL: %0d checks, %0d mismatches", e.sb.n_checks, e.sb.n_err))
        endfunction
    endclass
endpackage
