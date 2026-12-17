// bp_tests_pkg.sv - leaf-block directed/random tests (plan §4.3: T-B02..B04, B07,
// B09, B11, B12). Every scenario uses the same bp_env/RM-01 scoreboard and table
// compare; stimulus is deterministic per cycle except the constrained-random modes
// (seeded; +SEED=<n>, +CYCLES=<n>).
`include "uvm_macros.svh"
package bp_tests_pkg;
    import uvm_pkg::*;
    import bp_ref_pkg::*;
    import bp_pkg::*;

    typedef enum int {
        SC_LOOP    = 0,
        SC_PATTERN = 1,
        SC_CALLRET = 2,
        SC_ALIAS   = 3,
        SC_RESET   = 4,
        SC_RANDOM  = 5,
        SC_STRESS  = 6
    } bp_scenario_e;

    // ---------------------------------------------------------------- helpers
    function automatic bit [31:0] enc_b(int imm, bit [2:0] f3 = 3'b000);
        bit [12:0] i;
        i = imm[12:0];
        return {i[12], i[10:5], 5'd0, 5'd0, f3, i[4:1], i[11], 7'b1100011};
    endfunction
    function automatic bit [31:0] enc_jal(int imm);
        bit [20:0] i;
        i = imm[20:0];
        return {i[20], i[10:1], i[11], i[19:12], 5'd0, 7'b1101111};
    endfunction
    function automatic bit [31:0] enc_jalr(bit [4:0] rd, bit [4:0] rs1, int imm);
        bit [11:0] i;
        i = imm[11:0];
        return {i, rs1, 3'b000, rd, 7'b1100111};
    endfunction
    function automatic bit [31:0] enc_cbeqz(int imm); // c.beqz x8, imm
        bit [8:0] i;
        i = imm[8:0];
        return {3'b110, i[8], 2'b00, 3'b000, i[7:6], 1'b0, i[5], 2'b00, i[4:3], i[2:1], 1'b0, 1'b1};
    endfunction

    // ---------------------------------------------------------------- sequence
    class bp_leaf_seq extends uvm_sequence #(bp_cycle);
        `uvm_object_utils(bp_leaf_seq)
        bp_scenario_e scenario = SC_LOOP;
        int unsigned  cycles = 500;
        int unsigned  seed = 1;
        int unsigned  n_sent;

        function new(string name = "bp_leaf_seq"); super.new(name); endfunction

        function bp_cycle mk(string name = "t");
            bp_cycle t = bp_cycle::type_id::create(name);
            t.rst_n = 1'b1;
            return t;
        endfunction

        // Deterministic LCG PRNG: xsim 2023.2 does not implement $urandom/$urandom_range.
        int unsigned rand_state = 32'h1234_5678;
        function automatic int unsigned rnd32();
            rand_state = rand_state * 32'd1664525 + 32'd1013904223;
            return rand_state;
        endfunction
        function automatic int unsigned rnd_range(int unsigned lo, int unsigned hi);
            return lo + (rnd32() % (hi - lo + 1));
        endfunction

        task send(bp_cycle t);
            start_item(t);
            finish_item(t);
            n_sent++;
        endtask

        task reset_dut(int unsigned n = 3);
            bp_cycle t;
            repeat (n) begin
                t = mk("rst");
                t.rst_n = 1'b0;
                send(t);
            end
        endtask

        task idle(int unsigned n = 1);
            repeat (n) send(mk("idle"));
        endtask

        task bht_step(bit [31:0] idx, bit upd, bit taken);
            bp_cycle t = mk("bht");
            t.bht_rindex = idx; t.bht_rindex2 = idx;
            t.bht_upd_vd = upd; t.bht_upd_index = idx; t.bht_upd_taken = taken;
            send(t);
        endtask

        task btb_step(bit [31:0] qpc, bit upd, bit [31:0] pc, bit [31:0] target,
                      bit safe, bit cond, bit rvclo);
            bp_cycle t = mk("btb");
            t.btb_query_pc = qpc;
            t.btb_upd_vd = upd; t.btb_upd_pc = pc; t.btb_upd_target = target;
            t.btb_upd_safe = safe; t.btb_upd_is_cond = cond; t.btb_upd_rvclo = rvclo;
            send(t);
        endtask

        task ibtb_step(bit [31:0] qpc, bit upd, bit [31:0] pc, bit [31:0] target);
            bp_cycle t = mk("ibtb");
            t.ibtb_query_pc = qpc;
            t.ibtb_upd_vd = upd; t.ibtb_upd_pc = pc; t.ibtb_upd_target = target;
            send(t);
        endtask

        task ras_step(bit flush, bit push, bit pop, bit [31:0] data);
            bp_cycle t = mk("ras");
            t.ras_flush = flush; t.ras_push = push; t.ras_pop = pop; t.ras_data_i = data;
            send(t);
        endtask

        task btf_step(bit [31:0] instr, bit [31:0] pc, bit vd, bit bht_v, bit bht_t);
            bp_cycle t = mk("btf");
            t.btf_instr = instr; t.btf_pc = pc; t.btf_vd = vd;
            t.btf_bht_valid = bht_v; t.btf_bht_taken = bht_t;
            send(t);
        endtask

        // ------------------------------------------------------------ scenarios
        task do_loop();
            // B02: BHT loop pattern (taken x N then not-taken exit), BTB hit/miss,
            // BTFN backward/forward branches and direct jumps.
            reset_dut(); idle(1);
            repeat (4) bht_step(32'h040, 1'b1, 1'b1);   // warm -> 11 (saturated)
            bht_step(32'h040, 1'b0, 1'b0);              // read taken
            bht_step(32'h040, 1'b1, 1'b0);              // NT exit: 11->10
            bht_step(32'h040, 1'b1, 1'b0);              // 10->01
            bht_step(32'h040, 1'b0, 1'b0);
            bht_step(32'h040, 1'b1, 1'b0);              // 01->00
            bht_step(32'h040, 1'b0, 1'b0);
            // BTFN: backward branch taken with trained BHT; forward branch NT; jal.
            btf_step(enc_b(-8), 32'h0000_0400, 1'b1, 1'b1, 1'b1);
            btf_step(enc_b(-8), 32'h0000_0400, 1'b1, 1'b1, 1'b0);
            btf_step(enc_b(8),  32'h0000_0400, 1'b1, 1'b0, 1'b0);
            btf_step(enc_jal(16),32'h0000_0500, 1'b1, 1'b0, 1'b0);
            btf_step(enc_cbeqz(8),32'h0000_0600, 1'b1, 1'b0, 1'b0);
            btf_step(enc_b(8),  32'h0000_0400, 1'b1, 1'b0, 1'b0);
            // BTB: train the loop branch; hit/miss/tag-alias/overwrite; fetch fields.
            btb_step(32'h0000_0400, 1'b0, 32'h0000_0400, 32'h0, 1'b0, 1'b0, 1'b0); // cold miss
            btb_step(32'h0000_0400, 1'b1, 32'h0000_0400, 32'h0000_03F8, 1'b1, 1'b1, 1'b0);
            btb_step(32'h0000_0400, 1'b0, 32'h0, 32'h0, 1'b0, 1'b0, 1'b0);          // hit
            btb_step(32'h0000_0C00, 1'b0, 32'h0, 32'h0, 1'b0, 1'b0, 1'b0);          // same idx, tag miss
            idle(1);
        endtask

        task do_pattern();
            // B03: outcome patterns TT/TN/NT/NN, alternating, runs, saturation.
            reset_dut(); idle(1);
            // entry 0x050: TT then read
            bht_step(32'h050, 1'b1, 1'b1); bht_step(32'h050, 1'b1, 1'b1);
            bht_step(32'h050, 1'b0, 1'b0);
            // entry 0x051: TN then read
            bht_step(32'h051, 1'b1, 1'b1); bht_step(32'h051, 1'b1, 1'b0);
            bht_step(32'h051, 1'b0, 1'b0);
            // entry 0x052: NT then read
            bht_step(32'h052, 1'b1, 1'b0); bht_step(32'h052, 1'b1, 1'b1);
            bht_step(32'h052, 1'b0, 1'b0);
            // entry 0x053: NN then read
            bht_step(32'h053, 1'b1, 1'b0); bht_step(32'h053, 1'b1, 1'b0);
            bht_step(32'h053, 1'b0, 1'b0);
            // alternating on 0x054 and long run on 0x055
            repeat (6) begin
                bht_step(32'h054, 1'b1, 1'b1); bht_step(32'h054, 1'b1, 1'b0);
            end
            repeat (8) bht_step(32'h055, 1'b1, 1'b1);
            bht_step(32'h054, 1'b0, 1'b0);
            bht_step(32'h055, 1'b0, 0'b0);
            // BTFN on the trained entries (head/fetch-side read indices)
            btf_step(enc_b(8), 32'h0000_0400, 1'b1, 1'b1, 1'b1);
            btf_step(enc_b(8), 32'h0000_0400, 1'b1, 1'b1, 1'b0);
            // BTB with conditional entries safe/unsafe, rvclo class, jump class.
            btb_step(32'h0000_0800, 1'b1, 32'h0000_0800, 32'h0000_0810, 1'b1, 1'b1, 1'b0);
            btb_step(32'h0000_0800, 1'b0, 32'h0, 32'h0, 1'b0, 1'b0, 1'b0);
            btb_step(32'h0000_0840, 1'b1, 32'h0000_0844, 32'h0000_0850, 1'b0, 1'b1, 1'b1);
            btb_step(32'h0000_0844, 1'b0, 32'h0, 32'h0, 1'b0, 1'b0, 1'b0);
            btb_step(32'h0000_0880, 1'b1, 32'h0000_0880, 32'h0000_0900, 1'b1, 1'b0, 1'b0);
            btb_step(32'h0000_0880, 1'b0, 32'h0, 32'h0, 1'b0, 1'b0, 1'b0);
            idle(1);
        endtask

        task do_callret();
            // B04: x1/x5 call kinds, RVI/RVC return kinds, nesting 1..6, overflow,
            // underflow, simultaneous push+pop, flush; direct push/pop into leaf RAS.
            reset_dut(); idle(1);
            // unmatched return on empty stack
            ras_step(1'b0, 1'b0, 1'b1, 32'h0);
            // push chain depth 1..6 (depth 4 overflows: oldest entries evicted)
            for (int d = 1; d <= 6; d++) begin
                ras_step(1'b0, 1'b1, 1'b0, 32'h0000_2000 + d * 32'h10);
                idle(1);
            end
            // pop all six + one underflow pop
            for (int d = 0; d < 7; d++) begin
                ras_step(1'b0, 1'b0, 1'b1, 32'h0);
                idle(1);
            end
            // push+pop same cycle replaces top
            ras_step(1'b0, 1'b1, 1'b0, 32'h0000_3000);
            ras_step(1'b0, 1'b1, 1'b1, 32'h0000_3004);
            idle(1);
            // flush clears the stack
            ras_step(1'b1, 1'b0, 1'b0, 32'h0);
            idle(1);
            // BTFN for call/return encodings (RVI + compressed c.jal/c.jr)
            btf_step(enc_jal(16), 32'h0000_0500, 1'b1, 1'b0, 1'b0);
            btf_step(enc_jalr(5'd1, 5'd1, 0), 32'h0000_0500, 1'b1, 1'b0, 1'b0);
            btf_step(32'h0000_20EF, 32'h0000_0500, 1'b1, 1'b0, 1'b0); // c.jal +4
            btf_step(32'h0000_8082, 32'h0000_0500, 1'b1, 1'b0, 1'b0); // c.jr ra
            idle(1);
        endtask

        task do_alias();
            // B07: 2/3/4 branches sharing BTB index (different tag) and BHT index,
            // plus IBTB halfword-index/tag aliasing.
            reset_dut(); idle(1);
            // BTB: near/far branches with same pc[9:2], different tag (0x200 vs 0x600)
            btb_step(32'h0000_0600, 1'b0, 32'h0, 32'h0, 1'b0, 1'b0, 1'b0); // cold miss
            btb_step(32'h0000_0200, 1'b1, 32'h0000_0200, 32'h0000_0208, 1'b1, 1'b1, 1'b0);
            btb_step(32'h0000_0200, 1'b0, 32'h0, 32'h0, 1'b0, 1'b0, 1'b0); // hit near
            btb_step(32'h0000_0600, 1'b0, 32'h0, 32'h0, 1'b0, 1'b0, 1'b0); // tag miss
            btb_step(32'h0000_0600, 1'b1, 32'h0000_0600, 32'h0000_0608, 1'b1, 1'b1, 1'b0);
            btb_step(32'h0000_0600, 1'b0, 32'h0, 32'h0, 1'b0, 1'b0, 1'b0); // hit far
            btb_step(32'h0000_0200, 1'b0, 32'h0, 32'h0, 1'b0, 1'b0, 1'b0); // evicted
            // 4-way BTB index alias: 0x200/0x600/0xA00/0xE00 share index pc[9:2]=0x80,
            // tags differ (bits 11..10: 0,1,2,3); each new train evicts the previous entry.
            btb_step(32'h0000_0A00, 1'b1, 32'h0000_0A00, 32'h0000_0A08, 1'b1, 1'b1, 1'b0);
            btb_step(32'h0000_0A00, 1'b0, 32'h0, 32'h0, 1'b0, 1'b0, 1'b0); // hit 3rd alias
            btb_step(32'h0000_0E00, 1'b1, 32'h0000_0E00, 32'h0000_0E08, 1'b0, 1'b0, 1'b0);
            btb_step(32'h0000_0E00, 1'b0, 32'h0, 32'h0, 1'b0, 1'b0, 1'b0); // hit 4th alias
            btb_step(32'h0000_0A00, 1'b0, 32'h0, 32'h0, 1'b0, 1'b0, 1'b0); // evicted by 4th
            // BHT: two PCs with the same PC[10:1] (0x0400 and 0x0C00)
            bht_step(32'h0000_0400 >> 1, 1'b1, 1'b1);
            bht_step(32'h0000_0C00 >> 1, 1'b0, 1'b0); // same entry -> taken
            bht_step(32'h0000_0C00 >> 1, 1'b1, 1'b0);
            bht_step(32'h0000_0400 >> 1, 1'b0, 1'b0); // same entry -> NT
            // IBTB: same halfword index (0x300 vs 0x380), different tag
            ibtb_step(32'h0000_0300, 1'b1, 32'h0000_0300, 32'h0000_0340);
            ibtb_step(32'h0000_0300, 1'b0, 32'h0, 32'h0); // hit
            ibtb_step(32'h0000_0380, 1'b0, 32'h0, 32'h0); // tag miss
            ibtb_step(32'h0000_0380, 1'b1, 32'h0000_0380, 32'h0000_03C0);
            ibtb_step(32'h0000_0380, 1'b0, 32'h0, 32'h0); // hit
            ibtb_step(32'h0000_0300, 1'b0, 32'h0, 32'h0); // evicted
            // BTFN at the aliased PCs
            btf_step(enc_b(8), 32'h0000_0400, 1'b1, 1'b1, 1'b0);
            btf_step(enc_b(8), 32'h0000_0C00, 1'b1, 1'b1, 1'b0);
            idle(1);
        endtask

        task do_reset();
            // B09: reset mid-operation; state clean; outputs X-free; retrain.
            reset_dut(); idle(1);
            bht_step(32'h060, 1'b1, 1'b1); bht_step(32'h060, 1'b1, 1'b1);
            btb_step(32'h0000_0400, 1'b1, 32'h0000_0400, 32'h0000_0410, 1'b1, 1'b1, 1'b0);
            ibtb_step(32'h0000_0300, 1'b1, 32'h0000_0300, 32'h0000_0340);
            ras_step(1'b0, 1'b1, 1'b0, 32'h0000_2000);
            idle(1);
            // reset in the middle of activity (2 cycles), then idle release
            reset_dut(2); idle(2);
            // post-reset reads must be clean: untrained BHT, miss BTB/IBTB, empty RAS
            bht_step(32'h060, 1'b0, 1'b0);
            btb_step(32'h0000_0400, 1'b0, 32'h0, 32'h0, 1'b0, 1'b0, 1'b0);
            ibtb_step(32'h0000_0300, 1'b0, 32'h0, 32'h0);
            ras_step(1'b0, 1'b0, 1'b1, 32'h0);      // pop on empty after reset
            // retrain after reset (first update writes weak state again)
            bht_step(32'h060, 1'b1, 1'b1);
            bht_step(32'h060, 1'b0, 1'b0);
            btb_step(32'h0000_0400, 1'b1, 32'h0000_0400, 32'h0000_0420, 1'b0, 1'b0, 1'b0);
            btb_step(32'h0000_0400, 1'b0, 32'h0, 32'h0, 1'b0, 1'b0, 1'b0);
            ibtb_step(32'h0000_0300, 1'b1, 32'h0000_0300, 32'h0000_0380);
            ibtb_step(32'h0000_0300, 1'b0, 32'h0, 32'h0);
            ras_step(1'b0, 1'b1, 1'b0, 32'h0000_2100);
            idle(2);
        endtask

        task do_random(bit stress);
            // B11/B12: constrained-random leaf stream; all blocks, reset injection,
            // table compare at end. Deterministic per seed.
            int unsigned n;
            int unsigned rst_left = 0;
            bit [31:0] r;
            bit [31:0] instr_choices [0:5];
            int unsigned idx_max, pc_max;
            n = cycles;
            // stress mode deliberately concentrates indices/PCs to force aliasing and
            // saturation; random mode spans the full tables.
            idx_max = stress ? 31 : 1023;
            pc_max  = stress ? 127 : 2047;
            instr_choices[0] = enc_b(-8);
            instr_choices[1] = enc_b(16);
            instr_choices[2] = enc_jal(24);
            instr_choices[3] = enc_jalr(5'd1, 5'd1, 0);
            instr_choices[4] = enc_cbeqz(8);
            instr_choices[5] = 32'h0000_0013; // nop
            rand_state = (seed == 0) ? 32'h1234_5678 : seed;
            reset_dut(); idle(1);
            for (int unsigned i = 0; i < n; i++) begin
                bp_cycle t = mk("rnd");
                // occasional 2-cycle reset injection (mid-operation state clear)
                if (i > 0 && (i % 257) == 0) rst_left = 2;
                if (rst_left > 0) begin
                    t.rst_n = 1'b0;
                    rst_left--;
                    send(t);
                    continue;
                end
                // BHT read/update: random index, update ~40%
                t.bht_rindex  = rnd_range(0, idx_max);
                t.bht_rindex2 = rnd_range(0, idx_max);
                if (rnd_range(0, 99) < 40) begin
                    t.bht_upd_vd    = 1'b1;
                    t.bht_upd_index = rnd_range(0, idx_max);
                    t.bht_upd_taken = rnd_range(0, 1);
                end
                // BTB query every cycle; update ~30%
                t.btb_query_pc = (rnd_range(0, pc_max) << 1);
                if (rnd_range(0, 99) < 30) begin
                    t.btb_upd_vd      = 1'b1;
                    t.btb_upd_pc      = (rnd_range(0, pc_max) << 1);
                    t.btb_upd_target  = (rnd_range(0, pc_max) << 1);
                    t.btb_upd_safe    = rnd_range(0, 1);
                    t.btb_upd_is_cond = rnd_range(0, 1);
                    t.btb_upd_rvclo   = rnd_range(0, 1);
                end
                // IBTB query every cycle; update ~25%
                t.ibtb_query_pc = (rnd_range(0, pc_max) << 1);
                if (rnd_range(0, 99) < 25) begin
                    t.ibtb_upd_vd     = 1'b1;
                    t.ibtb_upd_pc     = (rnd_range(0, pc_max) << 1);
                    t.ibtb_upd_target = (rnd_range(0, pc_max) << 1);
                end
                // RAS: push/pop/flush combinations with random data
                r = rnd_range(0, 99);
                if (r < 25) t.ras_push = 1'b1;
                else if (r < 50) t.ras_pop = 1'b1;
                else if (r < 55) begin t.ras_push = 1'b1; t.ras_pop = 1'b1; end
                else if (r < 57) t.ras_flush = 1'b1;
                t.ras_data_i = (rnd_range(0, 4095) << 1);
                // BTFN every cycle with random control/non-control instruction
                t.btf_instr     = instr_choices[rnd_range(0, 5)];
                t.btf_pc        = (rnd_range(0, pc_max) << 1);
                t.btf_vd        = (rnd_range(0, 99) < 90);
                t.btf_bht_valid = rnd_range(0, 1);
                t.btf_bht_taken = rnd_range(0, 1);
                send(t);
            end
            idle(2);
        endtask

        task body();
            case (scenario)
                SC_LOOP:    do_loop();
                SC_PATTERN: do_pattern();
                SC_CALLRET: do_callret();
                SC_ALIAS:   do_alias();
                SC_RESET:   do_reset();
                SC_RANDOM:  do_random(1'b0);
                SC_STRESS:  do_random(1'b1);
                default:    do_loop();
            endcase
        endtask
    endclass

    // ---------------------------------------------------------------- tests
    class bp_leaf_test_base extends uvm_test;
        `uvm_component_utils(bp_leaf_test_base)
        bp_env e;
        function new(string name, uvm_component parent); super.new(name, parent); endfunction
        function void build_phase(uvm_phase phase);
            e = bp_env::type_id::create("e", this);
        endfunction

        virtual task run_sequence(); endtask

        task run_phase(uvm_phase phase);
            phase.raise_objection(this);
            run_sequence();
            #100ns;
            phase.drop_objection(this);
        endtask

        function void report_phase(uvm_phase phase);
            if (e.sb.n_err == 0 && e.sb.n_checks > 0)
                `uvm_info("BP_TEST", $sformatf("%s PASS: %0d checks, 0 mismatches",
                          get_type_name(), e.sb.n_checks), UVM_NONE)
            else
                `uvm_error("BP_TEST", $sformatf("%s FAIL: %0d checks, %0d mismatches",
                           get_type_name(), e.sb.n_checks, e.sb.n_err))
        endfunction
    endclass

    class bp_loop_directed extends bp_leaf_test_base;
        `uvm_component_utils(bp_loop_directed)
        function new(string name, uvm_component parent); super.new(name, parent); endfunction
        task run_sequence();
            bp_leaf_seq seq = bp_leaf_seq::type_id::create("seq");
            seq.scenario = SC_LOOP;
            seq.start(e.agt.sqr);
        endtask
    endclass

    class bp_pattern_directed extends bp_leaf_test_base;
        `uvm_component_utils(bp_pattern_directed)
        function new(string name, uvm_component parent); super.new(name, parent); endfunction
        task run_sequence();
            bp_leaf_seq seq = bp_leaf_seq::type_id::create("seq");
            seq.scenario = SC_PATTERN;
            seq.start(e.agt.sqr);
        endtask
    endclass

    class bp_callret_directed extends bp_leaf_test_base;
        `uvm_component_utils(bp_callret_directed)
        function new(string name, uvm_component parent); super.new(name, parent); endfunction
        task run_sequence();
            bp_leaf_seq seq = bp_leaf_seq::type_id::create("seq");
            seq.scenario = SC_CALLRET;
            seq.start(e.agt.sqr);
        endtask
    endclass

    class bp_alias_directed extends bp_leaf_test_base;
        `uvm_component_utils(bp_alias_directed)
        function new(string name, uvm_component parent); super.new(name, parent); endfunction
        task run_sequence();
            bp_leaf_seq seq = bp_leaf_seq::type_id::create("seq");
            seq.scenario = SC_ALIAS;
            seq.start(e.agt.sqr);
        endtask
    endclass

    class bp_reset_directed extends bp_leaf_test_base;
        `uvm_component_utils(bp_reset_directed)
        function new(string name, uvm_component parent); super.new(name, parent); endfunction
        task run_sequence();
            bp_leaf_seq seq = bp_leaf_seq::type_id::create("seq");
            seq.scenario = SC_RESET;
            seq.start(e.agt.sqr);
        endtask
    endclass

    class bp_random_test extends bp_leaf_test_base;
        `uvm_component_utils(bp_random_test)
        function new(string name, uvm_component parent); super.new(name, parent); endfunction
        task run_sequence();
            bp_leaf_seq seq = bp_leaf_seq::type_id::create("seq");
            int unsigned s = 1, c = 600;
            void'($value$plusargs("SEED=%d", s));
            void'($value$plusargs("CYCLES=%d", c));
            seq.scenario = SC_RANDOM; seq.seed = s; seq.cycles = c;
            `uvm_info("BP_TEST", $sformatf("random leaf seed=%0d cycles=%0d", s, c), UVM_LOW)
            seq.start(e.agt.sqr);
        endtask
    endclass

    class bp_stress_test extends bp_leaf_test_base;
        `uvm_component_utils(bp_stress_test)
        function new(string name, uvm_component parent); super.new(name, parent); endfunction
        task run_sequence();
            bp_leaf_seq seq = bp_leaf_seq::type_id::create("seq");
            int unsigned s = 7, c = 1000000;   // plan B12: long random >= 1M cycles; CYCLES=<n> for a quick run
            void'($value$plusargs("SEED=%d", s));
            void'($value$plusargs("CYCLES=%d", c));
            seq.scenario = SC_STRESS; seq.seed = s; seq.cycles = c;
            `uvm_info("BP_TEST", $sformatf("stress leaf seed=%0d cycles=%0d", s, c), UVM_LOW)
            seq.start(e.agt.sqr);
        endtask
    endclass
endpackage
