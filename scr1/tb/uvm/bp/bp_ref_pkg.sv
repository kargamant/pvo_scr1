// bp_ref_pkg.sv - RM-01: configurable behavioural reference model of the SCR1 predictor
// blocks, plus the verification configuration object shared with the environment.
//
// Independent of the RTL: written from the predictor specification (plan §2.4).
// The model is configured at run time from bp_cfg (sizes/enable-relevant storage), so the
// same scoreboard serves the default build and the configuration matrix builds.
`include "scr1_arch_description.svh"
package bp_ref_pkg;

class bp_cfg;
    int unsigned bht_size  = 1024;
    int unsigned bht_w     = 10;
    int unsigned btb_size  = 256;
    int unsigned btb_w     = 8;
    int unsigned ibtb_size = 64;
    int unsigned ibtb_w    = 6;
    int unsigned ras_depth = 4;
    int unsigned queue_depth = 4;

    // Compiled-in predictor structure enables (1 = structure present in this build).
    // Filled in tb_top from the SCR1_BP* macros; default all 1 = all-on build, so
    // the default RM-01 check set is unchanged. Config-matrix builds use these to
    // skip RM checks for structures compiled out of the RTL.
    bit en_bpred   = 1;
    bit en_dynamic = 1;
    bit en_btb     = 1;
    bit en_ras     = 1;
    bit en_ibtb    = 1;
    bit en_rviun   = 1;
    bit en_rvclo   = 1;

    function new();
    endfunction

    function string sprint();
        return $sformatf("BHT=%0d/%0d BTB=%0d/%0d IBTB=%0d/%0d RAS=%0d Q=%0d",
                         bht_size, bht_w, btb_size, btb_w, ibtb_size, ibtb_w, ras_depth, queue_depth);
    endfunction
endclass

// Negative-control mutation kinds for RM-01 (TP-064 / BPU-RISK-01 condition (g)).
// Selected only by +BP_MODEL_MUTATE=<kind> in the L1 scoreboard; MUT_NONE (default)
// leaves the reference model bit-identical to the unmutated RM-01. Each per-block
// kind injects one fault into the model's own computation (never into the DUT or
// into the scoreboard's pass/fail logic); table_* kinds inject a fault into the
// expected-table copy used only by the end-of-test table compare.
typedef enum int {
    MUT_NONE = 0,
    MUT_BHT,
    MUT_BTB,
    MUT_IBTB,
    MUT_RAS,
    MUT_BTFN,
    MUT_TABLE_BHT,
    MUT_TABLE_BTB,
    MUT_TABLE_IBTB,
    MUT_TABLE_RAS
} bp_mut_e;

function automatic bp_mut_e bp_mut_parse(input string s);
    case (s)
        "", "none", "off", "0": return MUT_NONE;
        "bht":         return MUT_BHT;
        "btb":         return MUT_BTB;
        "ibtb":        return MUT_IBTB;
        "ras":         return MUT_RAS;
        "btfn":        return MUT_BTFN;
        "table_bht":   return MUT_TABLE_BHT;
        "table_btb":   return MUT_TABLE_BTB;
        "table_ibtb":  return MUT_TABLE_IBTB;
        "table_ras":   return MUT_TABLE_RAS;
        default:       return MUT_NONE;
    endcase
endfunction

function automatic string bp_mut_name(input bp_mut_e k);
    case (k)
        MUT_BHT:        return "bht";
        MUT_BTB:        return "btb";
        MUT_IBTB:       return "ibtb";
        MUT_RAS:        return "ras";
        MUT_BTFN:       return "btfn";
        MUT_TABLE_BHT:  return "table_bht";
        MUT_TABLE_BTB:  return "table_btb";
        MUT_TABLE_IBTB: return "table_ibtb";
        MUT_TABLE_RAS:  return "table_ras";
        default:        return "none";
    endcase
endfunction

class bp_ref_model;
    bp_mut_e     mut = MUT_NONE;   // negative-control only; default off
    int unsigned n_mut_hits = 0;   // number of injected-fault activations
    int unsigned bht_n, bht_w;
    int unsigned btb_n, btb_w;
    int unsigned ibtb_n, ibtb_w;
    int unsigned ras_d;

    // BHT state
    bit          bht_valid[];
    bit [1:0]    bht_sat[];
    // BTB state
    bit          btb_valid[];
    bit [31:0]   btb_tag[];
    bit [31:0]   btb_target[];
    bit          btb_safe[];
    bit          btb_is_cond[];
    bit          btb_rvclo[];
    bit [31:0]   btb_bht_index[];
    // IBTB state
    bit          ibtb_valid[];
    bit [31:0]   ibtb_tag[];
    bit [31:0]   ibtb_target[];
    // RAS state (index 0 = top)
    bit          ras_valid[];
    bit [31:0]   ras_ra[];

    function new();
        bp_cfg d = new();
        configure(d);
    endfunction

    static function bit [31:0] mask_w(int unsigned w);
        if (w >= 32) return 32'hFFFF_FFFF;
        return (32'h1 << w) - 1;
    endfunction

    function void configure(bp_cfg cfg);
        bht_n  = cfg.bht_size;  bht_w  = cfg.bht_w;
        btb_n  = cfg.btb_size;  btb_w  = cfg.btb_w;
        ibtb_n = cfg.ibtb_size; ibtb_w = cfg.ibtb_w;
        ras_d  = cfg.ras_depth;
        bht_valid      = new[bht_n];
        bht_sat        = new[bht_n];
        btb_valid      = new[btb_n];
        btb_tag        = new[btb_n];
        btb_target     = new[btb_n];
        btb_safe       = new[btb_n];
        btb_is_cond    = new[btb_n];
        btb_rvclo      = new[btb_n];
        btb_bht_index  = new[btb_n];
        ibtb_valid     = new[ibtb_n];
        ibtb_tag       = new[ibtb_n];
        ibtb_target    = new[ibtb_n];
        ras_valid      = new[ras_d];
        ras_ra         = new[ras_d];
        reset();
    endfunction

    function void reset();
        for (int i = 0; i < bht_n; i++)  begin bht_valid[i] = 1'b0; bht_sat[i] = 2'b00; end
        for (int i = 0; i < btb_n; i++)  begin
            btb_valid[i] = 1'b0; btb_tag[i] = '0; btb_target[i] = '0;
            btb_safe[i] = 1'b0; btb_is_cond[i] = 1'b0; btb_rvclo[i] = 1'b0;
            btb_bht_index[i] = '0;
        end
        for (int i = 0; i < ibtb_n; i++) begin
            ibtb_valid[i] = 1'b0; ibtb_tag[i] = '0; ibtb_target[i] = '0;
        end
        for (int i = 0; i < ras_d; i++)  begin ras_valid[i] = 1'b0; ras_ra[i] = '0; end
    endfunction

    // ---------------- index helpers
    function int unsigned bht_idx(bit [31:0] idx);
        return idx & mask_w(bht_w);
    endfunction
    function int unsigned btb_idx(bit [31:0] pc);
        return (pc >> 2) & mask_w(btb_w);
    endfunction
    function bit [31:0] btb_tag_of(bit [31:0] pc);
        return pc >> (btb_w + 2);
    endfunction
    function int unsigned ibtb_idx(bit [31:0] pc);
        return (pc >> 1) & mask_w(ibtb_w);
    endfunction
    function bit [31:0] ibtb_tag_of(bit [31:0] pc);
        return pc >> (ibtb_w + 1);
    endfunction

    // ---------------- BHT
    function void bht_read(input bit [31:0] idx_raw,
                           output bit valid_o, output bit taken_o);
        int unsigned idx = bht_idx(idx_raw);
        valid_o = bht_valid[idx];
        taken_o = bht_sat[idx][1];
        // negative control: wrong BHT direction on a valid entry
        if (mut == MUT_BHT && valid_o) begin
            taken_o = ~taken_o;
            n_mut_hits++;
        end
    endfunction

    function void bht_update(input bit [31:0] idx_raw, input bit taken);
        int unsigned idx = bht_idx(idx_raw);
        bit was_valid = bht_valid[idx];
        bht_valid[idx] = 1'b1;
        if (!was_valid) begin
            bht_sat[idx] = taken ? 2'b10 : 2'b01;
        end else if (taken) begin
            if (bht_sat[idx] != 2'b11) bht_sat[idx] = bht_sat[idx] + 2'b01;
        end else begin
            if (bht_sat[idx] != 2'b00) bht_sat[idx] = bht_sat[idx] - 2'b01;
        end
    endfunction

    // ---------------- BTB
    function void btb_read(input bit [31:0] pc,
                           output bit hit_o, output bit [31:0] target_o,
                           output bit safe_o, output bit is_cond_o, output bit rvclo_o,
                           output bit [31:0] bht_index_o);
        int unsigned idx = btb_idx(pc);
        bit [31:0] tag = btb_tag_of(pc);
        hit_o = btb_valid[idx] && (btb_tag[idx] == tag);
        target_o = btb_target[idx];
        // negative control: BTB target off by 4 on a hit
        if (mut == MUT_BTB && hit_o) begin
            target_o = target_o ^ 32'h0000_0004;
            n_mut_hits++;
        end
        safe_o = btb_safe[idx];
        is_cond_o = btb_is_cond[idx];
        rvclo_o = btb_rvclo[idx];
        bht_index_o = btb_bht_index[idx];
    endfunction

    function void btb_update(input bit [31:0] pc, input bit [31:0] target,
                             input bit safe, input bit is_cond, input bit rvclo);
        int unsigned idx = btb_idx(pc);
        btb_valid[idx] = 1'b1;
        btb_tag[idx] = btb_tag_of(pc);
        btb_target[idx] = target;
        btb_safe[idx] = safe;
        btb_is_cond[idx] = is_cond;
        btb_rvclo[idx] = rvclo;
        btb_bht_index[idx] = bht_idx(pc >> 1); // bht index of the branch PC
    endfunction

    // D-02/OI-13: FENCE.I invalidates every BTB entry (valid bits only, as in RTL)
    function void btb_flush();
        for (int i = 0; i < btb_n; i++) btb_valid[i] = 1'b0;
    endfunction

    // ---------------- IBTB
    function void ibtb_read(input bit [31:0] pc,
                            output bit hit_o, output bit [31:0] target_o);
        int unsigned idx = ibtb_idx(pc);
        bit [31:0] tag = ibtb_tag_of(pc);
        hit_o = ibtb_valid[idx] && (ibtb_tag[idx] == tag);
        target_o = ibtb_target[idx];
        // negative control: IBTB target off by 4 on a hit
        if (mut == MUT_IBTB && hit_o) begin
            target_o = target_o ^ 32'h0000_0004;
            n_mut_hits++;
        end
    endfunction

    function void ibtb_update(input bit [31:0] pc, input bit [31:0] target);
        int unsigned idx = ibtb_idx(pc);
        ibtb_valid[idx] = 1'b1;
        ibtb_tag[idx] = ibtb_tag_of(pc);
        ibtb_target[idx] = target;
    endfunction

    // ---------------- RAS
    function void ras_update(input bit flush, input bit push, input bit pop,
                             input bit [31:0] data);
        bit          v[];
        bit [31:0]   r[];
        v = new[ras_d]; r = new[ras_d];
        for (int i = 0; i < ras_d; i++) begin v[i] = ras_valid[i]; r[i] = ras_ra[i]; end
        if (push) begin
            r[0] = data; v[0] = 1'b1;
            for (int i = 1; i < ras_d; i++) begin
                r[i] = ras_ra[i-1];
                v[i] = ras_valid[i-1];
            end
        end
        if (pop) begin
            for (int i = 0; i < ras_d-1; i++) begin
                r[i] = ras_ra[i+1];
                v[i] = ras_valid[i+1];
            end
            v[ras_d-1] = 1'b0;
            r[ras_d-1] = '0;
        end
        if (pop && push) begin
            for (int i = 0; i < ras_d; i++) begin v[i] = ras_valid[i]; r[i] = ras_ra[i]; end
            r[0] = data; v[0] = 1'b1;
        end
        if (flush) begin
            for (int i = 0; i < ras_d; i++) begin v[i] = 1'b0; r[i] = '0; end
        end
        // negative control: wrong RAS push data (top-of-stack bit 2 flipped)
        if (mut == MUT_RAS && push) begin
            r[0] = r[0] ^ 32'h0000_0004;
            n_mut_hits++;
        end
        for (int i = 0; i < ras_d; i++) begin ras_valid[i] = v[i]; ras_ra[i] = r[i]; end
    endfunction

    // ---------------- control-transfer class (RVI/RVC, link ABI x1/x5)
    typedef struct packed {
        bit is_call;
        bit is_return;
        bit is_ind;
    } ctrl_class_t;

    function ctrl_class_t classify(input bit [31:0] instr);
        bit rd_link, rs1_link;
        bit rvi_jal, rvi_jalr;
        bit rvc_jr, rvc_jalr, rvc_jal, rvc_jr_link;
        ctrl_class_t cc;
        rd_link  = (instr[11:7]  == 5'd1) | (instr[11:7]  == 5'd5);
        rs1_link = (instr[19:15] == 5'd1) | (instr[19:15] == 5'd5);
        rvi_jal  = (instr[6:0] == 7'b1101111);
        rvi_jalr = (instr[6:0] == 7'b1100111);
        rvc_jr   = (instr[1:0]==2'b10) & (instr[15:13]==3'b100)
                 & (instr[12]==1'b0) & (instr[11:7]!=5'd0) & (instr[6:2]==5'd0);
        rvc_jalr = (instr[1:0]==2'b10) & (instr[15:13]==3'b100)
                 & (instr[12]==1'b1) & (instr[11:7]!=5'd0) & (instr[6:2]==5'd0);
        rvc_jal  = (instr[1:0]==2'b01) & (instr[15:13]==3'b001);
        rvc_jr_link = (instr[11:7] == 5'd1) | (instr[11:7] == 5'd5);
        cc.is_call   = (rvi_jal & rd_link) | (rvi_jalr & rd_link) | rvc_jalr | rvc_jal;
        cc.is_return = (rvi_jalr & rs1_link & ~rd_link) | (rvc_jr & rvc_jr_link);
        cc.is_ind    = (rvi_jalr | rvc_jr | rvc_jalr) & ~cc.is_return;
        return cc;
    endfunction

    // ---------------- BTFN
    typedef struct packed {
        bit        taken;
        bit [31:0] target;
        bit        is_branch;
    } btf_result_t;

    function btf_result_t btfn_eval(input bit [31:0] instr, input bit [31:0] pc,
                                    input bit vd, input bit bht_valid_i, input bit bht_taken_i);
        bit [31:0] imm_j, imm_b, imm_cj, imm_cb, branch_imm;
        bit instr_j, instr_b, instr_cj, instr_cb;
        bit cond_btfn, cond_taken, instr_b_taken;
        btf_result_t res;

        imm_j  = { {12{instr[31]}}, instr[19:12], instr[20], instr[30:21], 1'b0 };
        imm_b  = { {19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'b0 };
        imm_cj = { {20{instr[12]}}, instr[12], instr[8], instr[10:9], instr[6], instr[7],
                   instr[2], instr[11], instr[5:3], 1'b0 };
        imm_cb = { {23{instr[12]}}, instr[12], instr[6:5], instr[2], instr[11:10],
                   instr[4:3], 1'b0 };

        instr_b  = (instr[6:0] == 7'b1100011);
        instr_j  = (instr[6:0] == 7'b1101111);
        instr_cb = (instr[1:0] == 2'b01) && ((instr[15:13] == 3'b110) || (instr[15:13] == 3'b111));
        instr_cj = (instr[1:0] == 2'b01) && ((instr[15:13] == 3'b101) || (instr[15:13] == 3'b001));

        branch_imm = imm_b;
        if (instr_j)       branch_imm = imm_j;
        else if (instr_b)  branch_imm = imm_b;
        else if (instr_cj) branch_imm = imm_cj;
        else if (instr_cb) branch_imm = imm_cb;

        cond_btfn = instr_b ? imm_b[31] : imm_cb[31];
        cond_taken = bht_valid_i ? bht_taken_i : cond_btfn;
        // negative control: wrong BTFN direction for conditional branches
        if (mut == MUT_BTFN && (instr_b || instr_cb)) begin
            cond_taken = ~cond_taken;
            n_mut_hits++;
        end
        instr_b_taken = (instr_b || instr_cb) && cond_taken;

        res.taken = vd && (instr_j || instr_cj || instr_b_taken);
        res.target = pc + branch_imm;
        res.is_branch = vd && (instr_j || instr_b || instr_cj || instr_cb);
        return res;
    endfunction
endclass

endpackage
