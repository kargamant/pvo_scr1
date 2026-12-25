// bpu_uvm_pkg.sv - L2 UVM environment for the SCR1 branch predictor work.
//
// Structure (UVM methodology): prog_agent (active) loads the program image through the
// backdoor port and mirrors it into the DPI ISS; retire_agent (passive) monitors the
// committed-instruction stream; the scoreboard compares every retired instruction with
// the independent ISA model; the test owns the objection and the pass/fail verdict.
`include "uvm_macros.svh"
package bpu_uvm_pkg;
    import uvm_pkg::*;
    import bp_ref_pkg::*;
    import bp_pred_pkg::*;

    import "DPI-C" function void iss_init(int reset_pc);
    import "DPI-C" function void iss_reset(int reset_pc);
    import "DPI-C" function void iss_load(int addr, int data);
    import "DPI-C" function int  iss_load_file(string path);
    import "DPI-C" function void iss_step();
    import "DPI-C" function int  iss_pc();
    import "DPI-C" function int  iss_pc_next();
    import "DPI-C" function int  iss_rd_addr();
    import "DPI-C" function int  iss_rd_wdata();
    import "DPI-C" function int  iss_trap();

    localparam bit [31:0] SIM_EXIT = 32'h0000_00F8;

    //---------------------------------------------------------------- items
    class prog_item extends uvm_sequence_item;
        `uvm_object_utils(prog_item)
        bit [31:0] addr;
        bit [31:0] data;
        bit        last;      // final word of the load: pulse boot to release reset
        function new(string name = "prog_item"); super.new(name); endfunction
        function string convert2string(); return $sformatf("0x%08h=0x%08h", addr, data); endfunction
    endclass

    class retire_item extends uvm_sequence_item;
        `uvm_object_utils(retire_item)
        logic [31:0] pc, pc_next, rd_wdata;
        logic [4:0]  rd_addr;
        logic        trap;
        function new(string name = "retire_item"); super.new(name); endfunction
        function string convert2string();
            return $sformatf("pc=0x%08h next=0x%08h rd=%0d data=0x%08h trap=%0b",
                             pc, pc_next, rd_addr, rd_wdata, trap);
        endfunction
    endclass

    //---------------------------------------------------------------- program agent
    class prog_driver extends uvm_driver #(prog_item);
        `uvm_component_utils(prog_driver)
        virtual prog_if vif;
        int unsigned n_written;
        function new(string name, uvm_component parent); super.new(name, parent); endfunction
        function void build_phase(uvm_phase phase);
            if (!uvm_config_db #(virtual prog_if)::get(this, "", "prog_vif", vif))
                `uvm_fatal("PROG/DRV", "no prog_vif in config_db")
        endfunction
        task run_phase(uvm_phase phase);
            prog_item t;
            vif.valid <= 1'b0;
            vif.boot  <= 1'b0;
            forever begin
                seq_item_port.get_next_item(t);
                // drive with non-blocking assignments: the DUT-side always_ff must see the
                // value at the NEXT edge (blocking writes race with it)
                vif.valid <= 1'b1;
                vif.addr  <= t.addr;
                vif.data  <= t.data;
                vif.boot  <= 1'b0;
                @(posedge vif.clk);
                while (!vif.ready) @(posedge vif.clk);
                vif.valid <= 1'b0;
                n_written++;
                seq_item_port.item_done();
                if (t.last) begin
                    // the last word is being written on this edge: pulse boot so the TB
                    // releases reset only after the memory image is complete
                    vif.boot <= 1'b1;
                    @(posedge vif.clk);
                    vif.boot <= 1'b0;
                end
            end
        endtask
    endclass

    class prog_agent extends uvm_agent;
        `uvm_component_utils(prog_agent)
        uvm_sequencer #(prog_item) sqr;
        prog_driver                drv;
        function new(string name, uvm_component parent); super.new(name, parent); endfunction
        function void build_phase(uvm_phase phase);
            sqr = uvm_sequencer #(prog_item)::type_id::create("sqr", this);
            drv = prog_driver::type_id::create("drv", this);
        endfunction
        function void connect_phase(uvm_phase phase);
            drv.seq_item_port.connect(sqr.seq_item_export);
        endfunction
    endclass

    //---------------------------------------------------------------- retire agent
    class retire_monitor extends uvm_monitor;
        `uvm_component_utils(retire_monitor)
        virtual rip_if vif;
        uvm_analysis_port #(retire_item) ap;
        function new(string name, uvm_component parent); super.new(name, parent); endfunction
        function void build_phase(uvm_phase phase);
            ap = new("ap", this);
            if (!uvm_config_db #(virtual rip_if)::get(this, "", "rip_vif", vif))
                `uvm_fatal("RET/MON", "no rip_vif in config_db")
        endfunction
        task run_phase(uvm_phase phase);
            retire_item t;
            forever begin
                // sample mid-cycle: the tap updates its outputs on the rising edge, so the
                // falling edge sees each retired instruction exactly once and race-free
                @(negedge vif.clk);
                if (vif.valid) begin
                    t = retire_item::type_id::create("t");
                    t.pc       = vif.pc;
                    t.pc_next  = vif.pc_next;
                    t.rd_addr  = vif.rd_addr;
                    t.rd_wdata = vif.rd_wdata;
                    t.trap     = vif.trap;
                    ap.write(t);
                end
            end
        endtask
    endclass

    class retire_agent extends uvm_agent;
        `uvm_component_utils(retire_agent)
        retire_monitor mon;
        uvm_analysis_port #(retire_item) ap;
        function new(string name, uvm_component parent); super.new(name, parent); endfunction
        function void build_phase(uvm_phase phase);
            mon = retire_monitor::type_id::create("mon", this);
        endfunction
        function void connect_phase(uvm_phase phase);
            ap = mon.ap;
        endfunction
    endclass

    //---------------------------------------------------------------- scoreboard
    class sb_l2 extends uvm_subscriber #(retire_item);
        `uvm_component_utils(sb_l2)
        int unsigned n, n_err, n_tail;
        bit          done;
        bit          active;
        bit          trap_seen;
        bit          allow_dut_trap; // +SB_ALLOW_DUT_TRAP: negative tests whose trap the ISS does not model
        bit          full_traps;     // +SB_FULL_TRAPS: compare the whole stream incl. handlers/mret
        virtual rip_if vif;

        function new(string name, uvm_component parent); super.new(name, parent); endfunction

        function void build_phase(uvm_phase phase);
            if (!uvm_config_db #(virtual rip_if)::get(this, "", "rip_vif", vif))
                `uvm_fatal("SB", "no rip_vif in config_db")
            allow_dut_trap = $test$plusargs("SB_ALLOW_DUT_TRAP");
            full_traps     = $test$plusargs("SB_FULL_TRAPS");
        endfunction

        // the comparison window is defined by the core's reset: every boot restarts both
        // the DUT and the ISS from the same state, so no test-side arming is needed
        task run_phase(uvm_phase phase);
            forever begin
                wait (!vif.rst_n);          // level-sensitive: the reset is low at time 0
                active = 1'b0;
                n = 0; n_err = 0; n_tail = 0; done = 0; trap_seen = 0;
                iss_reset(32'h200);
                wait (vif.rst_n);
                active = 1'b1;
            end
        endtask

        function void write(retire_item t);
            retire_item m;
            int unsigned v_pc, v_next, v_wdata;
            int          v_rd, v_trap;
            if (!active || done) return;
            // +SB_FULL_TRAPS: the ISS runs the full trap/handler/mret stream (the DPI
            // model is in full-trap mode with the same TDU/error model as L2), so every
            // DUT record including handlers and mret is compared field-by-field.
            // Default (envelope) mode: after the reference trapping record the ISS ends
            // (plan §3.5: the comparison window ends at the first reference trap). The
            // DUT continues through the trap handler: check the tail explicitly, do not
            // feed it to the ISS. The handler's own cause/EPC check is the trap test's
            // TB a0 gate.
            if (!full_traps && trap_seen) begin
                n_tail++;
                if (n_tail == 1 && t.pc !== 32'h0000_01C0) begin
                    n_err++;
                    if (n_err <= 10)
                        `uvm_error("L2", $sformatf("trap tail starts at pc=0x%08h (expected 0x000001c0)", t.pc))
                end
                if (t.trap === 1'b1) begin
                    n_err++;
                    if (n_err <= 10)
                        `uvm_error("L2", $sformatf("trap tail record #%0d traps again at pc=0x%08h", n_tail, t.pc))
                end
                if (t.pc === SIM_EXIT) begin
                    done = 1;
                    if (vif.a0 !== 32'd0) begin
                        n_err++;
                        if (n_err <= 10)
                            `uvm_error("L2", $sformatf("trap-tail completion: a0=0x%08h (expected 0)", vif.a0))
                    end
                end
                return;
            end
            iss_step();
            v_pc    = iss_pc();
            v_next  = iss_pc_next();
            v_rd    = iss_rd_addr();
            v_wdata = iss_rd_wdata();
            v_trap  = iss_trap();
            m = retire_item::type_id::create("m");
            m.pc       = v_pc[31:0];
            m.pc_next  = v_next[31:0];
            m.rd_addr  = v_rd[4:0];
            m.rd_wdata = v_wdata[31:0];
            m.trap     = v_trap[0];
            n++;
            // strict 4-state compare of every field, including trap.
            // In +SB_ALLOW_DUT_TRAP mode a DUT-only trap instruction is compared on
            // pc/pc_next only (the simplified ISS executed the load/store and reports
            // its rd result; a trapping DUT instruction does not write rd).
            if (t.pc !== m.pc || t.pc_next !== m.pc_next ||
                (!(allow_dut_trap && t.trap === 1'b1 && m.trap !== 1'b1) &&
                 (t.rd_addr !== m.rd_addr || t.rd_wdata !== m.rd_wdata ||
                  (!allow_dut_trap && t.trap !== m.trap)))) begin
                n_err++;
                if (n_err <= 10)
                    `uvm_error("L2", $sformatf("mismatch #%0d: dut %s | iss %s",
                                               n, t.convert2string(), m.convert2string()))
            end
            if (!full_traps && m.trap) trap_seen = 1'b1;
            // Negative-test mode (+SB_ALLOW_DUT_TRAP): the DUT takes a synchronous
            // trap the simplified ISS does not model (misaligned load/store). The
            // trapping instruction's architectural fields are still compared above;
            // the trap tail is then checked by the same path as an ISS trap: the next
            // retired PC must be the exception vector 0x1C0, no tail record may trap
            // again, and the handler (which verifies mcause/mtval) must exit with a0=0.
            if (!full_traps && allow_dut_trap && t.trap === 1'b1 && m.trap !== 1'b1) trap_seen = 1'b1;
            if (t.pc == SIM_EXIT) begin
                done = 1;
                if (vif.a0 !== 32'd0) begin
                    n_err++;
                    if (n_err <= 10)
                        `uvm_error("L2", $sformatf("completion: a0=0x%08h (expected 0)", vif.a0))
                end
            end
        endfunction

        function void report_phase(uvm_phase phase);
            `uvm_info("L2", $sformatf("%0d instructions compared, %0d trap-tail records, %0d mismatches%s",
                                      n, n_tail, n_err, done ? "" : " (stream ended early)"), UVM_LOW)
            if (!done) `uvm_error("L2", "compared window did not reach the end of the program")
        endfunction
    endclass

    //---------------------------------------------------------------- sequences
    class load_seq extends uvm_sequence #(prog_item);
        `uvm_object_utils(load_seq)
        bit [7:0] image [0:1024*1024-1];
        int unsigned n_bytes, n_words;
        function new(string name = "load_seq"); super.new(name); endfunction

        function void read(string file);
            int unsigned last;
            $readmemh(file, image);
            // image extent: last non-zero byte (the linker pads with zeros)
            last = 0;
            for (int i = 0; i < 1024*1024; i++) if (image[i] != 8'h00) last = i;
            n_bytes = ((last + 4) / 4) * 4;
            if (n_bytes < 4096) n_bytes = 4096;      // the reset vector and crt are low
            n_words = n_bytes / 4;
        endfunction

        task body();
            for (int w = 0; w < n_words; w++) begin
                prog_item t = prog_item::type_id::create("t");
                start_item(t);
                t.addr = 4 * w;
                t.data = {image[4*w+3], image[4*w+2], image[4*w+1], image[4*w]};
                t.last = (w == n_words - 1);
                iss_load(4 * w, t.data);
                finish_item(t);
            end
        endtask
    endclass

    //---------------------------------------------------------------- env
    class bpu_env extends uvm_env;
        `uvm_component_utils(bpu_env)
        prog_agent   prog;
        retire_agent retire;
        sb_l2        sb;
        bp_pred_monitor pred;
        function new(string name, uvm_component parent); super.new(name, parent); endfunction
        function void build_phase(uvm_phase phase);
            prog   = prog_agent::type_id::create("prog", this);
            retire = retire_agent::type_id::create("retire", this);
            sb     = sb_l2::type_id::create("sb", this);
            pred   = bp_pred_monitor::type_id::create("pred", this);
        endfunction
        function void connect_phase(uvm_phase phase);
            retire.ap.connect(sb.analysis_export);
        endfunction
    endclass

    //---------------------------------------------------------------- test
    class bpu_l2_test extends uvm_test;
        `uvm_component_utils(bpu_l2_test)
        bpu_env e;
        function new(string name, uvm_component parent); super.new(name, parent); endfunction
        function void build_phase(uvm_phase phase);
            e = bpu_env::type_id::create("e", this);
        endfunction
        task run_phase(uvm_phase phase);
            load_seq seq = load_seq::type_id::create("seq");
            virtual prog_if vif;
            string file;
            bit preload;
            int unsigned timeout_ns = 500000;
            void'($value$plusargs("TEST_TIMEOUT_NS=%d", timeout_ns));
            phase.raise_objection(this);
            if (!$value$plusargs("PROG=%s", file)) `uvm_fatal("TEST", "give +PROG=<program.hex>")
            if (!uvm_config_db #(virtual prog_if)::get(this, "", "prog_vif", vif))
                `uvm_fatal("TEST", "no prog_vif")
            iss_init(32'h200);
            seq.read(file);
            if (seq.n_words == 0) `uvm_fatal("TEST", $sformatf("%s: empty image", file))
            `uvm_info("TEST", $sformatf("%s: %0d bytes", file, seq.n_bytes), UVM_LOW)
            preload = $test$plusargs("PRELOAD");
            // the reference model needs the program image in both modes; parse the hex in C
            // so the byte layout does not depend on $readmemh's element granularity
            if (iss_load_file(file) == 0)
                `uvm_fatal("TEST", $sformatf("cannot load %s into the ISS", file))
            if (preload) begin
                `uvm_info("TEST", $sformatf("preloaded %0d words into the ISS", seq.n_words), UVM_LOW)
            end else begin
                seq.start(e.prog.sqr);
                `uvm_info("TEST", $sformatf("program words driven: %0d", e.prog.drv.n_written), UVM_LOW)
            end
            fork
                begin
                    wait (e.sb.done);
                    // +LATE_RESET_AT_END (CG-11 late): tb_top asserts a reset after the
                    // first SIM_EXIT and the program re-runs; keep the objection until
                    // the post-reset run completes so the reset event is sampled.
                    if ($test$plusargs("LATE_RESET_AT_END")) begin
                        wait (e.sb.vif.rst_n === 1'b0);
                        wait (e.sb.vif.rst_n === 1'b1);
                        wait (e.sb.done === 1'b1);
                    end
                end
                begin #(timeout_ns * 1ns); end
            join_any
            if (e.sb.n_err == 0 && e.sb.done)
                `uvm_info("TEST", $sformatf("PASS: %0d instructions", e.sb.n), UVM_NONE)
            else
                `uvm_error("TEST", $sformatf("FAIL: %0d mismatches, done=%0b, %0d instructions",
                                             e.sb.n_err, e.sb.done, e.sb.n))
            phase.drop_objection(this);
        endtask
    endclass
endpackage
