// bp_trace_pkg.sv - B10 (BPU-T-B10 / TP-063 / F-026): offline/L1 replay of a pipeline
// trace captured from the core simulation (core tb_top +BP_TRACE=<path>).
//
// The trace carries, per core clock, the actual leaf-block inputs and observed DUT
// outputs of scr1_pipe_bht/btb/ibtb/ras/bpred in the committed core, plus the final
// BHT/BTB/IBTB/RAS table snapshot. This package parses that file, replays the input
// stream through the L1 UVM environment (the same leaf DUT + RM-01 reference model
// and scoreboard as the other L1 tests), and additionally compares:
//   (a) the L1 DUT outputs cycle-by-cycle against the captured core DUT outputs;
//   (b) the replayed inputs against the captured inputs (alignment / fidelity);
//   (c) the final L1 DUT tables and RM-01 model tables against the core table dump.
// The existing bp_scoreboard still performs DUT vs RM-01 on every cycle and on the
// final tables. Counts of every comparison and mismatch are reported.
//
// Negative control: +BP_TRACE_MUTATE=<output|table_bht|table_btb|table_ras|table_ibtb>
// corrupts one loaded expectation before replay; the test must then FAIL with a
// non-zero mismatch count. (A trace file can also be corrupted externally.)
`include "uvm_macros.svh"
`include "scr1_arch_description.svh"
package bp_trace_pkg;
    import uvm_pkg::*;
    import bp_ref_pkg::*;
    import bp_pkg::*;

    // ---------------------------------------------------------------- trace item
    class bp_trace_item;
        // captured leaf inputs (same fields as bp_cycle stimulus)
        logic        rst_n;
        logic [31:0] bht_rindex, bht_rindex2, bht_upd_index;
        logic        bht_upd_vd, bht_upd_taken;
        logic [31:0] btb_query_pc, btb_upd_pc, btb_upd_target;
        logic        btb_upd_vd, btb_upd_safe, btb_upd_is_cond, btb_upd_rvclo;
        logic [31:0] ibtb_query_pc, ibtb_upd_pc, ibtb_upd_target;
        logic        ibtb_upd_vd;
        logic        ras_flush, ras_push, ras_pop;
        logic [31:0] ras_data_i;
        logic [31:0] btf_instr, btf_pc;
        logic        btf_vd, btf_bht_valid, btf_bht_taken;

        // captured core DUT outputs (expected values for replay)
        logic        bht_valid_o, bht_taken_o, bht_valid2_o, bht_taken2_o;
        logic        btb_hit_o, btb_safe_o, btb_is_cond_o, btb_rvclo_o;
        logic [31:0] btb_target_o, btb_bht_index_o;
        logic        ibtb_hit_o;
        logic [31:0] ibtb_target_o;
        logic        ras_valid_o;
        logic [31:0] ras_data_o;
        logic        btf_predict_taken_o, btf_is_branch_o;
        logic [31:0] btf_predict_pc_o;

        function new(); endfunction
    endclass

    // ---------------------------------------------------------------- trace data
    class bp_trace_data;
        bp_trace_item items[$];
        int unsigned  n_items;

        // core table snapshot
        logic        bht_valid[];
        logic [1:0]  bht_sat[];
        logic        btb_valid[];
        logic [31:0] btb_tag[], btb_target[];
        logic        btb_safe[], btb_is_cond[], btb_rvclo[];
        logic [31:0] btb_bht_index[];
        logic        ibtb_valid[];
        logic [31:0] ibtb_tag[], ibtb_target[];
        logic        ras_valid[];
        logic [31:0] ras_ra[];

        int unsigned n_bht_rows, n_btb_rows, n_ibtb_rows, n_ras_rows;
        int unsigned n_bht_valid, n_btb_valid, n_ibtb_valid, n_ras_valid;
        int unsigned n_in_x_fields;      // core input fields sanitized (X/Z -> 0)
        int unsigned n_in_x_bits;
        string       err_msg;

        // 4-state X/Z bits of an input field are don't-care in the core trace
        // (e.g. btb_bht_index=0 when the BTB entry is invalid, update data when
        // upd_vd=0, reset-phase values). RM-01 is a 2-state model, so the replay
        // canonicalises them to 0; core outputs that are X are masked in the
        // comparison (reported separately).
        function automatic logic [31:0] sanitize32(input logic [31:0] v);
            logic [31:0] r;
            for (int b = 0; b < 32; b++)
                r[b] = (v[b] === 1'b1) ? 1'b1 : 1'b0;
            return r;
        endfunction

        function new();
            bht_valid      = new[4096];
            bht_sat        = new[4096];
            btb_valid      = new[256];
            btb_tag        = new[256];
            btb_target     = new[256];
            btb_safe       = new[256];
            btb_is_cond    = new[256];
            btb_rvclo      = new[256];
            btb_bht_index  = new[256];
            ibtb_valid     = new[64];
            ibtb_tag       = new[64];
            ibtb_target    = new[64];
            ras_valid      = new[8];
            ras_ra         = new[8];
            for (int i = 0; i < 4096; i++) begin bht_valid[i] = 1'b0; bht_sat[i] = 2'b00; end
            for (int i = 0; i < 256; i++) begin
                btb_valid[i] = 1'b0; btb_tag[i] = '0; btb_target[i] = '0;
                btb_safe[i] = 1'b0; btb_is_cond[i] = 1'b0; btb_rvclo[i] = 1'b0;
                btb_bht_index[i] = '0;
            end
            for (int i = 0; i < 64; i++) begin ibtb_valid[i] = 1'b0; ibtb_tag[i] = '0; ibtb_target[i] = '0; end
            for (int i = 0; i < 8; i++)  begin ras_valid[i] = 1'b0; ras_ra[i] = '0; end
        endfunction

        // Parse the trace written by core tb_top +BP_TRACE (format v1: 3 '#' header
        // lines, then whitespace-separated tokens; every numeric value is a 32-bit
        // binary token so 4-state X/Z round-trips bit-exactly).
        function bit load(string path, bp_cfg cfg);
            int fd, r, n;
            string line, tag, sub;
            int unsigned cyc, idx;
            logic [31:0] v;
            logic [31:0] f[43];
            bp_trace_item it;
            err_msg = "";
            n_items = 0;
            n_bht_rows = 0; n_btb_rows = 0; n_ibtb_rows = 0; n_ras_rows = 0;
            n_bht_valid = 0; n_btb_valid = 0; n_ibtb_valid = 0; n_ras_valid = 0;
            n_in_x_fields = 0; n_in_x_bits = 0;
            items.delete();
            fd = $fopen(path, "r");
            if (fd == 0) begin err_msg = $sformatf("cannot open %s", path); return 0; end
            // header: exactly 3 '#' lines emitted by the capture block
            r = $fgets(line, fd);
            if (r == 0 || line.substr(0, 0) != "#") begin
                err_msg = $sformatf("%s: missing BP_TRACE header", path); $fclose(fd); return 0;
            end
            void'($fgets(line, fd));
            void'($fgets(line, fd));
            r = $fscanf(fd, "%s", tag);
            while (r == 1) begin
                if (tag == "C") begin
                    r = $fscanf(fd, "%d", cyc);
                    if (r != 1) begin err_msg = "malformed C cycle number"; $fclose(fd); return 0; end
                    for (int i = 0; i < 43; i++) begin
                        r = $fscanf(fd, "%b", f[i]);
                        if (r != 1) begin
                            err_msg = $sformatf("cycle %0d: truncated at field %0d", cyc, i);
                            $fclose(fd); return 0;
                        end
                    end
                    it = new();
                    it.rst_n           = f[0][0];
                    it.bht_rindex      = f[1];
                    it.bht_rindex2     = f[2];
                    it.bht_upd_vd      = f[3][0];
                    it.bht_upd_index   = f[4];
                    it.bht_upd_taken   = f[5][0];
                    it.btb_query_pc    = f[6];
                    it.btb_upd_vd      = f[7][0];
                    it.btb_upd_pc      = f[8];
                    it.btb_upd_target  = f[9];
                    it.btb_upd_safe    = f[10][0];
                    it.btb_upd_is_cond = f[11][0];
                    it.btb_upd_rvclo   = f[12][0];
                    it.ibtb_query_pc   = f[13];
                    it.ibtb_upd_vd     = f[14][0];
                    it.ibtb_upd_pc     = f[15];
                    it.ibtb_upd_target = f[16];
                    it.ras_flush       = f[17][0];
                    it.ras_push        = f[18][0];
                    it.ras_pop         = f[19][0];
                    it.ras_data_i      = f[20];
                    it.btf_instr       = f[21];
                    it.btf_pc          = f[22];
                    it.btf_vd          = f[23][0];
                    it.btf_bht_valid   = f[24][0];
                    it.btf_bht_taken   = f[25][0];
                    // inputs f[0..25]: replace X/Z bits with 0 (count fields/bits)
                    for (int k = 0; k <= 25; k++) begin
                        if ($isunknown(f[k])) begin
                            n_in_x_fields++;
                            for (int b = 0; b < 32; b++)
                                if (f[k][b] !== 1'b0 && f[k][b] !== 1'b1) n_in_x_bits++;
                        end
                        f[k] = sanitize32(f[k]);
                    end
                    it.rst_n           = f[0][0];
                    it.bht_rindex      = f[1];
                    it.bht_rindex2     = f[2];
                    it.bht_upd_vd      = f[3][0];
                    it.bht_upd_index   = f[4];
                    it.bht_upd_taken   = f[5][0];
                    it.btb_query_pc    = f[6];
                    it.btb_upd_vd      = f[7][0];
                    it.btb_upd_pc      = f[8];
                    it.btb_upd_target  = f[9];
                    it.btb_upd_safe    = f[10][0];
                    it.btb_upd_is_cond = f[11][0];
                    it.btb_upd_rvclo   = f[12][0];
                    it.ibtb_query_pc   = f[13];
                    it.ibtb_upd_vd     = f[14][0];
                    it.ibtb_upd_pc     = f[15];
                    it.ibtb_upd_target = f[16];
                    it.ras_flush       = f[17][0];
                    it.ras_push        = f[18][0];
                    it.ras_pop         = f[19][0];
                    it.ras_data_i      = f[20];
                    it.btf_instr       = f[21];
                    it.btf_pc          = f[22];
                    it.btf_vd          = f[23][0];
                    it.btf_bht_valid   = f[24][0];
                    it.btf_bht_taken   = f[25][0];
                    it.bht_valid_o     = f[26][0];
                    it.bht_taken_o     = f[27][0];
                    it.bht_valid2_o    = f[28][0];
                    it.bht_taken2_o    = f[29][0];
                    it.btb_hit_o       = f[30][0];
                    it.btb_target_o    = f[31];
                    it.btb_safe_o      = f[32][0];
                    it.btb_is_cond_o   = f[33][0];
                    it.btb_rvclo_o     = f[34][0];
                    it.btb_bht_index_o = f[35];
                    it.ibtb_hit_o      = f[36][0];
                    it.ibtb_target_o   = f[37];
                    it.ras_valid_o     = f[38][0];
                    it.ras_data_o      = f[39];
                    it.btf_predict_taken_o = f[40][0];
                    it.btf_predict_pc_o    = f[41];
                    it.btf_is_branch_o     = f[42][0];
                    items.push_back(it);
                    n_items++;
                end else if (tag == "T") begin
                    r = $fscanf(fd, "%s", sub);
                    if (r != 1) begin err_msg = "malformed T tag"; $fclose(fd); return 0; end
                    r = $fscanf(fd, "%d", idx);
                    if (r != 1) begin err_msg = "malformed T index"; $fclose(fd); return 0; end
                    if (sub == "BHT") begin
                        if (idx >= cfg.bht_size) begin
                            err_msg = $sformatf("BHT index %0d >= cfg %0d", idx, cfg.bht_size); $fclose(fd); return 0;
                        end
                        for (int i = 0; i < 2; i++) begin r = $fscanf(fd, "%b", f[i]); if (r != 1) begin err_msg = "truncated T BHT"; $fclose(fd); return 0; end end
                        bht_valid[idx] = f[0][0];
                        bht_sat[idx]   = f[1][1:0];
                        n_bht_rows++;
                    end else if (sub == "BTB") begin
                        if (idx >= cfg.btb_size) begin
                            err_msg = $sformatf("BTB index %0d >= cfg %0d", idx, cfg.btb_size); $fclose(fd); return 0;
                        end
                        for (int i = 0; i < 7; i++) begin r = $fscanf(fd, "%b", f[i]); if (r != 1) begin err_msg = "truncated T BTB"; $fclose(fd); return 0; end end
                        btb_valid[idx]     = f[0][0];
                        btb_tag[idx]       = f[1];
                        btb_target[idx]    = f[2];
                        btb_safe[idx]      = f[3][0];
                        btb_is_cond[idx]   = f[4][0];
                        btb_rvclo[idx]     = f[5][0];
                        btb_bht_index[idx] = f[6];
                        n_btb_rows++;
                    end else if (sub == "IBTB") begin
                        if (idx >= cfg.ibtb_size) begin
                            err_msg = $sformatf("IBTB index %0d >= cfg %0d", idx, cfg.ibtb_size); $fclose(fd); return 0;
                        end
                        for (int i = 0; i < 3; i++) begin r = $fscanf(fd, "%b", f[i]); if (r != 1) begin err_msg = "truncated T IBTB"; $fclose(fd); return 0; end end
                        ibtb_valid[idx]  = f[0][0];
                        ibtb_tag[idx]    = f[1];
                        ibtb_target[idx] = f[2];
                        n_ibtb_rows++;
                    end else if (sub == "RAS") begin
                        if (idx >= cfg.ras_depth) begin
                            err_msg = $sformatf("RAS index %0d >= cfg %0d", idx, cfg.ras_depth); $fclose(fd); return 0;
                        end
                        for (int i = 0; i < 2; i++) begin r = $fscanf(fd, "%b", f[i]); if (r != 1) begin err_msg = "truncated T RAS"; $fclose(fd); return 0; end end
                        ras_valid[idx] = f[0][0];
                        ras_ra[idx]    = f[1];
                        n_ras_rows++;
                    end else begin
                        err_msg = $sformatf("unknown table tag %s", sub); $fclose(fd); return 0;
                    end
                end else if (tag == "E") begin
                    r = $fscanf(fd, "%s", sub);
                    break;
                end else begin
                    err_msg = $sformatf("unknown token %s", tag); $fclose(fd); return 0;
                end
                r = $fscanf(fd, "%s", tag);
            end
            $fclose(fd);
            if (n_bht_rows != cfg.bht_size || n_btb_rows != cfg.btb_size ||
                n_ibtb_rows != cfg.ibtb_size || n_ras_rows != cfg.ras_depth) begin
                err_msg = $sformatf("table row count mismatch: BHT %0d/%0d BTB %0d/%0d IBTB %0d/%0d RAS %0d/%0d",
                                    n_bht_rows, cfg.bht_size, n_btb_rows, cfg.btb_size,
                                    n_ibtb_rows, cfg.ibtb_size, n_ras_rows, cfg.ras_depth);
                return 0;
            end
            if (n_items == 0) begin err_msg = "trace has no C records"; return 0; end
            for (int i = 0; i < cfg.bht_size; i++)  if (bht_valid[i])  n_bht_valid++;
            for (int i = 0; i < cfg.btb_size; i++)  if (btb_valid[i])  n_btb_valid++;
            for (int i = 0; i < cfg.ibtb_size; i++) if (ibtb_valid[i]) n_ibtb_valid++;
            for (int i = 0; i < cfg.ras_depth; i++) if (ras_valid[i])  n_ras_valid++;
            return 1;
        endfunction
    endclass

    // ---------------------------------------------------------------- replay seq
    class bp_trace_replay_seq extends uvm_sequence #(bp_cycle);
        `uvm_object_utils(bp_trace_replay_seq)
        bp_trace_data data;
        function new(string name = "bp_trace_replay_seq"); super.new(name); endfunction
        task body();
            foreach (data.items[i]) begin
                bp_trace_item it = data.items[i];
                bp_cycle t = bp_cycle::type_id::create("t");
                t.rst_n           = it.rst_n;
                t.bht_rindex      = it.bht_rindex;
                t.bht_rindex2     = it.bht_rindex2;
                t.bht_upd_vd      = it.bht_upd_vd;
                t.bht_upd_index   = it.bht_upd_index;
                t.bht_upd_taken   = it.bht_upd_taken;
                t.btb_query_pc    = it.btb_query_pc;
                t.btb_upd_vd      = it.btb_upd_vd;
                t.btb_upd_pc      = it.btb_upd_pc;
                t.btb_upd_target  = it.btb_upd_target;
                t.btb_upd_safe    = it.btb_upd_safe;
                t.btb_upd_is_cond = it.btb_upd_is_cond;
                t.btb_upd_rvclo   = it.btb_upd_rvclo;
                t.ibtb_query_pc   = it.ibtb_query_pc;
                t.ibtb_upd_vd     = it.ibtb_upd_vd;
                t.ibtb_upd_pc     = it.ibtb_upd_pc;
                t.ibtb_upd_target = it.ibtb_upd_target;
                t.ras_flush       = it.ras_flush;
                t.ras_push        = it.ras_push;
                t.ras_pop         = it.ras_pop;
                t.ras_data_i      = it.ras_data_i;
                t.btf_instr       = it.btf_instr;
                t.btf_pc          = it.btf_pc;
                t.btf_vd          = it.btf_vd;
                t.btf_bht_valid   = it.btf_bht_valid;
                t.btf_bht_taken   = it.btf_bht_taken;
                start_item(t);
                finish_item(t);
            end
        endtask
    endclass

    // ---------------------------------------------------------------- observer
    class bp_trace_obs extends uvm_subscriber #(bp_cycle);
        `uvm_component_utils(bp_trace_obs)
        bp_cycle q[$];
        int unsigned n_seen;
        function new(string name, uvm_component parent); super.new(name, parent); endfunction
        function void write(bp_cycle t);
            bp_cycle c = new("obs");
            n_seen++;
            c.rst_n           = t.rst_n;
            c.bht_rindex      = t.bht_rindex;
            c.bht_rindex2     = t.bht_rindex2;
            c.bht_upd_vd      = t.bht_upd_vd;
            c.bht_upd_index   = t.bht_upd_index;
            c.bht_upd_taken   = t.bht_upd_taken;
            c.btb_query_pc    = t.btb_query_pc;
            c.btb_upd_vd      = t.btb_upd_vd;
            c.btb_upd_pc      = t.btb_upd_pc;
            c.btb_upd_target  = t.btb_upd_target;
            c.btb_upd_safe    = t.btb_upd_safe;
            c.btb_upd_is_cond = t.btb_upd_is_cond;
            c.btb_upd_rvclo   = t.btb_upd_rvclo;
            c.ibtb_query_pc   = t.ibtb_query_pc;
            c.ibtb_upd_vd     = t.ibtb_upd_vd;
            c.ibtb_upd_pc     = t.ibtb_upd_pc;
            c.ibtb_upd_target = t.ibtb_upd_target;
            c.ras_flush       = t.ras_flush;
            c.ras_push        = t.ras_push;
            c.ras_pop         = t.ras_pop;
            c.ras_data_i      = t.ras_data_i;
            c.btf_instr       = t.btf_instr;
            c.btf_pc          = t.btf_pc;
            c.btf_vd          = t.btf_vd;
            c.btf_bht_valid   = t.btf_bht_valid;
            c.btf_bht_taken   = t.btf_bht_taken;
            c.bht_valid_o     = t.bht_valid_o;
            c.bht_taken_o     = t.bht_taken_o;
            c.bht_valid2_o    = t.bht_valid2_o;
            c.bht_taken2_o    = t.bht_taken2_o;
            c.btb_hit_o       = t.btb_hit_o;
            c.btb_target_o    = t.btb_target_o;
            c.btb_safe_o      = t.btb_safe_o;
            c.btb_is_cond_o   = t.btb_is_cond_o;
            c.btb_rvclo_o     = t.btb_rvclo_o;
            c.btb_bht_index_o = t.btb_bht_index_o;
            c.ibtb_hit_o      = t.ibtb_hit_o;
            c.ibtb_target_o   = t.ibtb_target_o;
            c.ras_valid_o     = t.ras_valid_o;
            c.ras_data_o      = t.ras_data_o;
            c.btf_predict_taken_o = t.btf_predict_taken_o;
            c.btf_predict_pc_o    = t.btf_predict_pc_o;
            c.btf_is_branch_o     = t.btf_is_branch_o;
            q.push_back(c);
        endfunction
    endclass

    // ---------------------------------------------------------------- test
    class bp_trace_replay extends uvm_test;
        `uvm_component_utils(bp_trace_replay)
        bp_env        e;
        bp_trace_obs  obs;
        bp_cfg        cfg;
        virtual bp_state_if st_vif;

        bp_trace_data data;
        string        trace_path;
        string        mut_mode;
        int unsigned  start_idx;
        bit           aligned;

        int unsigned  n_in_checks, n_in_err;
        int unsigned  n_out_checks, n_out_err, n_out_masked;
        int unsigned  n_tab_entries, n_tab_checks, n_tab_err;
        int unsigned  n_rm_tab_entries, n_rm_tab_checks, n_rm_tab_err;
        int unsigned  n_tab_mismatch_entries;
        int unsigned  n_mutated;

        function new(string name, uvm_component parent); super.new(name, parent); endfunction

        function void build_phase(uvm_phase phase);
            e   = bp_env::type_id::create("e", this);
            obs = bp_trace_obs::type_id::create("obs", this);
            if (!uvm_config_db #(bp_cfg)::get(this, "", "bp_cfg", cfg)) cfg = new();
            if (!uvm_config_db #(virtual bp_state_if)::get(this, "", "bp_state_vif", st_vif))
                `uvm_fatal("BP_TRACE_REPLAY", "no bp_state_vif in config_db")
        endfunction

        function void connect_phase(uvm_phase phase);
            e.agt.mon.ap.connect(obs.analysis_export);
        endfunction

        // Negative control: corrupt one loaded expectation (never the DUT/model).
        function void apply_mutation(string mode);
            bp_trace_item it;
            if (mode == "output") begin
                foreach (data.items[i]) begin
                    it = data.items[i];
                    if (it.btb_hit_o === 1'b1) begin
                        it.btb_target_o = it.btb_target_o ^ 32'h0000_0004;
                        n_mutated = 1;
                        `uvm_info("BP_TRACE_REPLAY", $sformatf("MUTATION output: core cycle %0d expected btb_target_o[2] flipped -> %08h", i, it.btb_target_o), UVM_NONE)
                        return;
                    end
                end
                `uvm_fatal("BP_TRACE_REPLAY", "MUTATION output: no BTB hit in trace")
            end else if (mode == "table_bht") begin
                for (int i = 0; i < cfg.bht_size; i++) begin
                    if (data.bht_valid[i] === 1'b1) begin
                        data.bht_sat[i] = data.bht_sat[i] ^ 2'b01;
                        n_mutated = 1;
                        `uvm_info("BP_TRACE_REPLAY", $sformatf("MUTATION table_bht: expected BHT sat[%0d] flipped -> %b", i, data.bht_sat[i]), UVM_NONE)
                        return;
                    end
                end
                `uvm_fatal("BP_TRACE_REPLAY", "MUTATION table_bht: no valid BHT entry in trace")
            end else if (mode == "table_btb") begin
                for (int i = 0; i < cfg.btb_size; i++) begin
                    if (data.btb_valid[i] === 1'b1) begin
                        data.btb_target[i] = data.btb_target[i] ^ 32'h0000_0004;
                        n_mutated = 1;
                        `uvm_info("BP_TRACE_REPLAY", $sformatf("MUTATION table_btb: expected BTB target[%0d] bit2 flipped -> %08h", i, data.btb_target[i]), UVM_NONE)
                        return;
                    end
                end
                `uvm_fatal("BP_TRACE_REPLAY", "MUTATION table_btb: no valid BTB entry in trace")
            end else if (mode == "table_ibtb") begin
                for (int i = 0; i < cfg.ibtb_size; i++) begin
                    if (data.ibtb_valid[i] === 1'b1) begin
                        data.ibtb_target[i] = data.ibtb_target[i] ^ 32'h0000_0004;
                        n_mutated = 1;
                        `uvm_info("BP_TRACE_REPLAY", $sformatf("MUTATION table_ibtb: expected IBTB target[%0d] bit2 flipped -> %08h", i, data.ibtb_target[i]), UVM_NONE)
                        return;
                    end
                end
                `uvm_fatal("BP_TRACE_REPLAY", "MUTATION table_ibtb: no valid IBTB entry in trace")
            end else if (mode == "table_ras") begin
                for (int i = 0; i < cfg.ras_depth; i++) begin
                    if (data.ras_valid[i] === 1'b1) begin
                        data.ras_ra[i] = data.ras_ra[i] ^ 32'h0000_0004;
                        n_mutated = 1;
                        `uvm_info("BP_TRACE_REPLAY", $sformatf("MUTATION table_ras: expected RAS ra[%0d] bit2 flipped -> %08h", i, data.ras_ra[i]), UVM_NONE)
                        return;
                    end
                end
                `uvm_fatal("BP_TRACE_REPLAY", "MUTATION table_ras: no valid RAS entry in trace")
            end else begin
                `uvm_fatal("BP_TRACE_REPLAY", $sformatf("unknown +BP_TRACE_MUTATE=%s (output|table_bht|table_btb|table_ibtb|table_ras)", mode))
            end
        endfunction

        // Compare a DUT output field against the captured core output. Core X/Z
        // bits (uninitialised/don't-care in the 4-state core) are masked: the field
        // is counted as masked and not compared; known core bits are compared with
        // 4-state case equality (DUT X where core is known is a mismatch).
        function void out_cmp(logic [31:0] dut_v, logic [31:0] core_v, string name, int unsigned cyc);
            if ($isunknown(core_v)) begin
                n_out_masked++;
                return;
            end
            n_out_checks++;
            if (dut_v !== core_v) begin
                n_out_err++;
                if (n_out_err <= 20)
                    `uvm_error("BP_TRACE_REPLAY", $sformatf("cycle %0d %s: dut=%08h core=%08h", cyc, name, dut_v, core_v))
            end
        endfunction

        function void tab_chk(bit ok, string msg);
            n_tab_checks++;
            if (!ok) begin
                n_tab_err++;
                if (n_tab_err <= 20) `uvm_error("BP_TRACE_REPLAY", msg)
            end
        endfunction

        function void rm_tab_chk(bit ok, string msg);
            n_rm_tab_checks++;
            if (!ok) begin
                n_rm_tab_err++;
                if (n_rm_tab_err <= 20) `uvm_error("BP_TRACE_REPLAY", msg)
            end
        endfunction

        // Compare the captured trace against the L1 observations/DUT/model.
        function void compare_all();
            int unsigned n = data.items.size();
            int unsigned s;
            bit found = 0;
            bp_cycle o;
            bp_trace_item ex;

            // ---- find the replay window in the monitor stream by input identity
            if (obs.q.size() < n) begin
                `uvm_error("BP_TRACE_REPLAY", $sformatf("observer saw only %0d cycles, need %0d", obs.q.size(), n))
                return;
            end
            for (s = 0; s + n <= obs.q.size(); s++) begin
                bit ok = 1;
                for (int i = 0; i < n && ok; i++) begin
                    o  = obs.q[s+i];
                    ex = data.items[i];
                    if (o.rst_n !== ex.rst_n[0] ||
                        o.bht_rindex !== ex.bht_rindex ||
                        o.bht_rindex2 !== ex.bht_rindex2 ||
                        o.bht_upd_vd !== ex.bht_upd_vd[0] ||
                        o.bht_upd_index !== ex.bht_upd_index ||
                        o.bht_upd_taken !== ex.bht_upd_taken[0] ||
                        o.btb_query_pc !== ex.btb_query_pc ||
                        o.btb_upd_vd !== ex.btb_upd_vd[0] ||
                        o.btb_upd_pc !== ex.btb_upd_pc ||
                        o.btb_upd_target !== ex.btb_upd_target ||
                        o.btb_upd_safe !== ex.btb_upd_safe[0] ||
                        o.btb_upd_is_cond !== ex.btb_upd_is_cond[0] ||
                        o.btb_upd_rvclo !== ex.btb_upd_rvclo[0] ||
                        o.ibtb_query_pc !== ex.ibtb_query_pc ||
                        o.ibtb_upd_vd !== ex.ibtb_upd_vd[0] ||
                        o.ibtb_upd_pc !== ex.ibtb_upd_pc ||
                        o.ibtb_upd_target !== ex.ibtb_upd_target ||
                        o.ras_flush !== ex.ras_flush[0] ||
                        o.ras_push !== ex.ras_push[0] ||
                        o.ras_pop !== ex.ras_pop[0] ||
                        o.ras_data_i !== ex.ras_data_i ||
                        o.btf_instr !== ex.btf_instr ||
                        o.btf_pc !== ex.btf_pc ||
                        o.btf_vd !== ex.btf_vd[0] ||
                        o.btf_bht_valid !== ex.btf_bht_valid[0] ||
                        o.btf_bht_taken !== ex.btf_bht_taken[0])
                        ok = 0;
                end
                if (ok) begin found = 1; break; end
            end
            aligned = found;
            start_idx = found ? s : 0;
            if (!found) begin
                `uvm_error("BP_TRACE_REPLAY", $sformatf("replay input stream not found in %0d observed monitor cycles", obs.q.size()))
                return;
            end
            `uvm_info("BP_TRACE_REPLAY", $sformatf("replay window aligned at observed cycle %0d of %0d (trace cycles %0d): inputs 26 fields/cycle match",
                      start_idx, obs.q.size(), n), UVM_LOW)

            // ---- per-cycle comparisons: inputs (fidelity) + DUT outputs vs core
            for (int i = 0; i < n; i++) begin
                o  = obs.q[start_idx+i];
                ex = data.items[i];
                // inputs: 26 field checks (counted once per aligned cycle)
                n_in_checks += 26;
                // outputs: 17 field comparisons against the captured core DUT outputs
                out_cmp({31'b0, o.bht_valid_o}, {31'b0, ex.bht_valid_o}, "BHT valid", i);
                out_cmp({31'b0, o.bht_taken_o}, {31'b0, ex.bht_taken_o}, "BHT taken", i);
                out_cmp({31'b0, o.bht_valid2_o}, {31'b0, ex.bht_valid2_o}, "BHT valid2", i);
                out_cmp({31'b0, o.bht_taken2_o}, {31'b0, ex.bht_taken2_o}, "BHT taken2", i);
                out_cmp({31'b0, o.btb_hit_o}, {31'b0, ex.btb_hit_o}, "BTB hit", i);
                out_cmp(o.btb_target_o, ex.btb_target_o, "BTB target", i);
                out_cmp({31'b0, o.btb_safe_o}, {31'b0, ex.btb_safe_o}, "BTB safe", i);
                out_cmp({31'b0, o.btb_is_cond_o}, {31'b0, ex.btb_is_cond_o}, "BTB is_cond", i);
                out_cmp({31'b0, o.btb_rvclo_o}, {31'b0, ex.btb_rvclo_o}, "BTB rvclo", i);
                out_cmp(o.btb_bht_index_o, ex.btb_bht_index_o, "BTB bht_index", i);
                out_cmp({31'b0, o.ibtb_hit_o}, {31'b0, ex.ibtb_hit_o}, "IBTB hit", i);
                out_cmp(o.ibtb_target_o, ex.ibtb_target_o, "IBTB target", i);
                out_cmp({31'b0, o.ras_valid_o}, {31'b0, ex.ras_valid_o}, "RAS valid", i);
                out_cmp(o.ras_data_o, ex.ras_data_o, "RAS data", i);
                out_cmp({31'b0, o.btf_predict_taken_o}, {31'b0, ex.btf_predict_taken_o}, "BTFN taken", i);
                out_cmp(o.btf_predict_pc_o, ex.btf_predict_pc_o, "BTFN target", i);
                out_cmp({31'b0, o.btf_is_branch_o}, {31'b0, ex.btf_is_branch_o}, "BTFN is_branch", i);
            end

            // ---- final table compare: L1 DUT vs core dump and RM-01 vs core dump
            for (int i = 0; i < cfg.bht_size; i++) begin
                n_tab_entries++;
                tab_chk(st_vif.bht_valid[i] === data.bht_valid[i],
                        $sformatf("table BHT valid[%0d]: dut=%b core=%b", i, st_vif.bht_valid[i], data.bht_valid[i]));
                tab_chk(st_vif.bht_sat[i] === data.bht_sat[i],
                        $sformatf("table BHT sat[%0d]: dut=%b core=%b", i, st_vif.bht_sat[i], data.bht_sat[i]));
                n_rm_tab_entries++;
                rm_tab_chk(e.sb.m.bht_valid[i] == data.bht_valid[i],
                           $sformatf("RM table BHT valid[%0d]: rm=%b core=%b", i, e.sb.m.bht_valid[i], data.bht_valid[i]));
                rm_tab_chk(e.sb.m.bht_sat[i] == data.bht_sat[i],
                           $sformatf("RM table BHT sat[%0d]: rm=%b core=%b", i, e.sb.m.bht_sat[i], data.bht_sat[i]));
            end
            for (int i = 0; i < cfg.btb_size; i++) begin
                n_tab_entries++;
                tab_chk(st_vif.btb_valid[i] === data.btb_valid[i],
                        $sformatf("table BTB valid[%0d]: dut=%b core=%b", i, st_vif.btb_valid[i], data.btb_valid[i]));
                if (data.btb_valid[i] === 1'b1) begin
                    tab_chk(st_vif.btb_tag[i] === data.btb_tag[i],
                            $sformatf("table BTB tag[%0d]: dut=%08h core=%08h", i, st_vif.btb_tag[i], data.btb_tag[i]));
                    tab_chk(st_vif.btb_target[i] === data.btb_target[i],
                            $sformatf("table BTB target[%0d]: dut=%08h core=%08h", i, st_vif.btb_target[i], data.btb_target[i]));
                    tab_chk(st_vif.btb_safe[i] === data.btb_safe[i],
                            $sformatf("table BTB safe[%0d]: dut=%b core=%b", i, st_vif.btb_safe[i], data.btb_safe[i]));
                    tab_chk(st_vif.btb_is_cond[i] === data.btb_is_cond[i],
                            $sformatf("table BTB is_cond[%0d]: dut=%b core=%b", i, st_vif.btb_is_cond[i], data.btb_is_cond[i]));
                    tab_chk(st_vif.btb_rvclo[i] === data.btb_rvclo[i],
                            $sformatf("table BTB rvclo[%0d]: dut=%b core=%b", i, st_vif.btb_rvclo[i], data.btb_rvclo[i]));
                    tab_chk(st_vif.btb_bht_index[i] === data.btb_bht_index[i],
                            $sformatf("table BTB bht_index[%0d]: dut=%08h core=%08h", i, st_vif.btb_bht_index[i], data.btb_bht_index[i]));
                end
                n_rm_tab_entries++;
                rm_tab_chk(e.sb.m.btb_valid[i] == data.btb_valid[i],
                           $sformatf("RM table BTB valid[%0d]: rm=%b core=%b", i, e.sb.m.btb_valid[i], data.btb_valid[i]));
                if (data.btb_valid[i] === 1'b1) begin
                    rm_tab_chk(e.sb.m.btb_tag[i] == data.btb_tag[i],
                               $sformatf("RM table BTB tag[%0d]: rm=%08h core=%08h", i, e.sb.m.btb_tag[i], data.btb_tag[i]));
                    rm_tab_chk(e.sb.m.btb_target[i] == data.btb_target[i],
                               $sformatf("RM table BTB target[%0d]: rm=%08h core=%08h", i, e.sb.m.btb_target[i], data.btb_target[i]));
                    rm_tab_chk(e.sb.m.btb_safe[i] == data.btb_safe[i],
                               $sformatf("RM table BTB safe[%0d]: rm=%b core=%b", i, e.sb.m.btb_safe[i], data.btb_safe[i]));
                    rm_tab_chk(e.sb.m.btb_is_cond[i] == data.btb_is_cond[i],
                               $sformatf("RM table BTB is_cond[%0d]: rm=%b core=%b", i, e.sb.m.btb_is_cond[i], data.btb_is_cond[i]));
                    rm_tab_chk(e.sb.m.btb_rvclo[i] == data.btb_rvclo[i],
                               $sformatf("RM table BTB rvclo[%0d]: rm=%b core=%b", i, e.sb.m.btb_rvclo[i], data.btb_rvclo[i]));
                    rm_tab_chk(e.sb.m.btb_bht_index[i] == data.btb_bht_index[i],
                               $sformatf("RM table BTB bht_index[%0d]: rm=%08h core=%08h", i, e.sb.m.btb_bht_index[i], data.btb_bht_index[i]));
                end
            end
            for (int i = 0; i < cfg.ibtb_size; i++) begin
                n_tab_entries++;
                tab_chk(st_vif.ibtb_valid[i] === data.ibtb_valid[i],
                        $sformatf("table IBTB valid[%0d]: dut=%b core=%b", i, st_vif.ibtb_valid[i], data.ibtb_valid[i]));
                if (data.ibtb_valid[i] === 1'b1) begin
                    tab_chk(st_vif.ibtb_tag[i] === data.ibtb_tag[i],
                            $sformatf("table IBTB tag[%0d]: dut=%08h core=%08h", i, st_vif.ibtb_tag[i], data.ibtb_tag[i]));
                    tab_chk(st_vif.ibtb_target[i] === data.ibtb_target[i],
                            $sformatf("table IBTB target[%0d]: dut=%08h core=%08h", i, st_vif.ibtb_target[i], data.ibtb_target[i]));
                end
                n_rm_tab_entries++;
                rm_tab_chk(e.sb.m.ibtb_valid[i] == data.ibtb_valid[i],
                           $sformatf("RM table IBTB valid[%0d]: rm=%b core=%b", i, e.sb.m.ibtb_valid[i], data.ibtb_valid[i]));
                if (data.ibtb_valid[i] === 1'b1) begin
                    rm_tab_chk(e.sb.m.ibtb_tag[i] == data.ibtb_tag[i],
                               $sformatf("RM table IBTB tag[%0d]: rm=%08h core=%08h", i, e.sb.m.ibtb_tag[i], data.ibtb_tag[i]));
                    rm_tab_chk(e.sb.m.ibtb_target[i] == data.ibtb_target[i],
                               $sformatf("RM table IBTB target[%0d]: rm=%08h core=%08h", i, e.sb.m.ibtb_target[i], data.ibtb_target[i]));
                end
            end
            for (int i = 0; i < cfg.ras_depth; i++) begin
                n_tab_entries++;
                tab_chk(st_vif.ras_valid[i] === data.ras_valid[i],
                        $sformatf("table RAS valid[%0d]: dut=%b core=%b", i, st_vif.ras_valid[i], data.ras_valid[i]));
                if (data.ras_valid[i] === 1'b1)
                    tab_chk(st_vif.ras_ra[i] === data.ras_ra[i],
                            $sformatf("table RAS ra[%0d]: dut=%08h core=%08h", i, st_vif.ras_ra[i], data.ras_ra[i]));
                n_rm_tab_entries++;
                rm_tab_chk(e.sb.m.ras_valid[i] == data.ras_valid[i],
                           $sformatf("RM table RAS valid[%0d]: rm=%b core=%b", i, e.sb.m.ras_valid[i], data.ras_valid[i]));
                if (data.ras_valid[i] === 1'b1)
                    rm_tab_chk(e.sb.m.ras_ra[i] == data.ras_ra[i],
                               $sformatf("RM table RAS ra[%0d]: rm=%08h core=%08h", i, e.sb.m.ras_ra[i], data.ras_ra[i]));
            end
        endfunction

        task run_phase(uvm_phase phase);
            bp_trace_replay_seq seq;
            string err;
            phase.raise_objection(this);
            if (!$value$plusargs("BP_TRACE=%s", trace_path))
                `uvm_fatal("BP_TRACE_REPLAY", "give +BP_TRACE=<core trace file>")
            data = new();
            if (!data.load(trace_path, cfg)) begin
                `uvm_fatal("BP_TRACE_REPLAY", $sformatf("cannot load trace %s: %s", trace_path, data.err_msg))
            end
            `uvm_info("BP_TRACE_REPLAY", $sformatf("loaded %s: %0d cycle records; core final tables BHT=%0d (valid %0d) BTB=%0d (valid %0d) IBTB=%0d (valid %0d) RAS=%0d (valid %0d); input X/Z sanitised: %0d fields / %0d bits (X/Z -> 0)",
                      trace_path, data.n_items, data.n_bht_rows, data.n_bht_valid,
                      data.n_btb_rows, data.n_btb_valid, data.n_ibtb_rows, data.n_ibtb_valid,
                      data.n_ras_rows, data.n_ras_valid, data.n_in_x_fields, data.n_in_x_bits), UVM_LOW)
            mut_mode = "";
            if ($value$plusargs("BP_TRACE_MUTATE=%s", mut_mode)) apply_mutation(mut_mode);
            seq = bp_trace_replay_seq::type_id::create("seq");
            seq.data = data;
            seq.start(e.agt.sqr);
            // let the monitor observe the last driven cycle (+ trailing idle cycles)
            #50ns;
            compare_all();
            phase.drop_objection(this);
        endtask

        function void report_phase(uvm_phase phase);
            bit pass;
            if (data == null) begin
                `uvm_error("BP_TRACE_REPLAY", "FAIL: trace not loaded")
                return;
            end
            pass = aligned && (n_out_err == 0) && (n_in_err == 0) &&
                   (n_tab_err == 0) && (n_rm_tab_err == 0) &&
                   (e.sb.n_err == 0) && (n_out_checks > 0) && (e.sb.n_checks > 0) &&
                   (n_tab_entries > 0) && (n_rm_tab_entries > 0);
            `uvm_info("BP_TRACE_REPLAY", $sformatf("SUMMARY cycles=%0d core_cycles=%0d aligned=%0b start=%0d mutated=%0d input_x_fields=%0d input_x_bits=%0d output_masked_fields=%0d | replay-vs-core outputs: %0d checks, %0d mismatches | inputs: %0d matched fields | DUT-vs-RM01 scoreboard: %0d checks, %0d mismatches | tables DUT-vs-core: %0d entries, %0d checks, %0d mismatches | tables RM01-vs-core: %0d entries, %0d checks, %0d mismatches | core valid entries BHT=%0d BTB=%0d IBTB=%0d RAS=%0d",
                      data.n_items, data.n_items, aligned, start_idx, n_mutated,
                      data.n_in_x_fields, data.n_in_x_bits, n_out_masked,
                      n_out_checks, n_out_err, n_in_checks,
                      e.sb.n_checks, e.sb.n_err,
                      n_tab_entries, n_tab_checks, n_tab_err,
                      n_rm_tab_entries, n_rm_tab_checks, n_rm_tab_err,
                      data.n_bht_valid, data.n_btb_valid, data.n_ibtb_valid, data.n_ras_valid), UVM_NONE)
            if (pass)
                `uvm_info("BP_TRACE_REPLAY", $sformatf("PASS: %0d cycles replayed, 0 mismatches (outputs %0d checks, tables %0d+%0d checks, scoreboard %0d checks)",
                          data.n_items, n_out_checks, n_tab_checks, n_rm_tab_checks, e.sb.n_checks), UVM_NONE)
            else
                `uvm_error("BP_TRACE_REPLAY", $sformatf("FAIL: aligned=%0b out_err=%0d tab_err=%0d rm_tab_err=%0d sb_err=%0d",
                           aligned, n_out_err, n_tab_err, n_rm_tab_err, e.sb.n_err))
        endfunction
    endclass
endpackage
