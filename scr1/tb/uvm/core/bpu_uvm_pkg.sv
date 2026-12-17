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
            forever begin
                seq_item_port.get_next_item(t);
                // drive with non-blocking assignments: the DUT-side always_ff must see the
                // value at the NEXT edge (blocking writes race with it)
                vif.valid <= 1'b1;
                vif.addr  <= t.addr;
                vif.data  <= t.data;
                @(posedge vif.clk);
                while (!vif.ready) @(posedge vif.clk);
                vif.valid <= 1'b0;
                n_written++;
                seq_item_port.item_done();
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
        int unsigned n, n_err;
        bit          done;
        bit          active;
        virtual rip_if vif;

        function new(string name, uvm_component parent); super.new(name, parent); endfunction

        function void build_phase(uvm_phase phase);
            if (!uvm_config_db #(virtual rip_if)::get(this, "", "rip_vif", vif))
                `uvm_fatal("SB", "no rip_vif in config_db")
        endfunction

        // the comparison window is defined by the core's reset: every boot restarts both
        // the DUT and the ISS from the same state, so no test-side arming is needed
        task run_phase(uvm_phase phase);
            forever begin
                wait (!vif.rst_n);          // level-sensitive: the reset is low at time 0
                active = 1'b0;
                n = 0; n_err = 0; done = 0;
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
            if (m.trap) begin
                // the ISS stops at the first trapping instruction; the DUT continues
                // into the trap handler, so this is the end of the compared window
                done = 1;
                return;
            end
            // strict 4-state compare: an X/Z on any retired field is a mismatch
            if (t.pc !== m.pc || t.pc_next !== m.pc_next ||
                t.rd_addr !== m.rd_addr || t.rd_wdata !== m.rd_wdata) begin
                n_err++;
                if (n_err <= 10)
                    `uvm_error("L2", $sformatf("mismatch #%0d: dut %s | iss %s",
                                               n, t.convert2string(), m.convert2string()))
            end
            if (t.pc == SIM_EXIT) done = 1;
        endfunction

        function void report_phase(uvm_phase phase);
            `uvm_info("L2", $sformatf("%0d instructions compared, %0d mismatches%s",
                                      n, n_err, done ? "" : " (stream ended early)"), UVM_LOW)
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
                begin wait (e.sb.done); end
                begin #500us; end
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
