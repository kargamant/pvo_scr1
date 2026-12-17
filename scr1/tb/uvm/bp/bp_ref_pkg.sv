// bp_ref_pkg.sv - RM-01: behavioural reference model of the SCR1 predictor blocks.
//
// Independent of the RTL: written from the predictor specification (plan §2.4).
// It models BHT, BTB, IBTB, RAS and BTFN state and combinational outputs.
`include "scr1_arch_description.svh"
package bp_ref_pkg;

// Default configuration values (must match scr1_arch_description.svh at the baseline).
localparam int unsigned BP_BHT_N  = 1024;
localparam int unsigned BP_BHT_W  = 10;
localparam int unsigned BP_BTB_N  = 256;
localparam int unsigned BP_BTB_W  = 8;
localparam int unsigned BP_IBTB_N = 64;
localparam int unsigned BP_IBTB_W = 6;
localparam int unsigned BP_RAS_D  = 4;

class bp_ref_model;
    // BHT state
    bit [BP_BHT_N-1:0]   bht_valid;
    bit [1:0]            bht_sat [0:BP_BHT_N-1];
    // BTB state
    bit [BP_BTB_N-1:0]   btb_valid;
    bit [31:0]           btb_tag [0:BP_BTB_N-1];
    bit [31:0]           btb_target [0:BP_BTB_N-1];
    bit                  btb_safe [0:BP_BTB_N-1];
    bit                  btb_is_cond [0:BP_BTB_N-1];
    bit                  btb_rvclo [0:BP_BTB_N-1];
    bit [BP_BHT_W-1:0]   btb_bht_index [0:BP_BTB_N-1];
    // IBTB state
    bit [BP_IBTB_N-1:0]  ibtb_valid;
    bit [31:0]           ibtb_tag [0:BP_IBTB_N-1];
    bit [31:0]           ibtb_target [0:BP_IBTB_N-1];
    // RAS state (index 0 = top)
    bit [BP_RAS_D-1:0]   ras_valid;
    bit [31:0]           ras_ra [0:BP_RAS_D-1];

    function void reset();
        bht_valid  = '0;
        for (int i = 0; i < BP_BHT_N; i++)  bht_sat[i] = 2'b00;
        btb_valid  = '0;
        for (int i = 0; i < BP_BTB_N; i++) begin
            btb_tag[i] = '0; btb_target[i] = '0;
            btb_safe[i] = 1'b0; btb_is_cond[i] = 1'b0; btb_rvclo[i] = 1'b0;
            btb_bht_index[i] = '0;
        end
        ibtb_valid = '0;
        for (int i = 0; i < BP_IBTB_N; i++) begin
            ibtb_tag[i] = '0; ibtb_target[i] = '0;
        end
        ras_valid = '0;
        for (int i = 0; i < BP_RAS_D; i++) ras_ra[i] = '0;
    endfunction

    // ---------------- BHT
    function void bht_read(input logic [BP_BHT_W-1:0] idx,
                           output bit valid_o, output bit taken_o);
        valid_o = bht_valid[idx];
        taken_o = bht_sat[idx][1];
    endfunction

    function void bht_update(input logic [BP_BHT_W-1:0] idx, input bit taken);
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
    function void btb_read(input logic [31:0] pc,
                           output bit hit_o, output bit [31:0] target_o,
                           output bit safe_o, output bit is_cond_o, output bit rvclo_o,
                           output bit [BP_BHT_W-1:0] bht_index_o);
        logic [BP_BTB_W-1:0] idx = pc[BP_BTB_W+1:2];
        logic [31:0] tag = pc[31:BP_BTB_W+2];
        hit_o = btb_valid[idx] && (btb_tag[idx] == tag);
        target_o = btb_target[idx];
        safe_o = btb_safe[idx];
        is_cond_o = btb_is_cond[idx];
        rvclo_o = btb_rvclo[idx];
        bht_index_o = btb_bht_index[idx];
    endfunction

    function void btb_update(input logic [31:0] pc, input logic [31:0] target,
                             input bit safe, input bit is_cond, input bit rvclo);
        logic [BP_BTB_W-1:0] idx = pc[BP_BTB_W+1:2];
        btb_valid[idx] = 1'b1;
        btb_tag[idx] = pc[31:BP_BTB_W+2];
        btb_target[idx] = target;
        btb_safe[idx] = safe;
        btb_is_cond[idx] = is_cond;
        btb_rvclo[idx] = rvclo;
        btb_bht_index[idx] = pc[BP_BHT_W:1];
    endfunction

    // ---------------- IBTB
    function void ibtb_read(input logic [31:0] pc,
                            output bit hit_o, output bit [31:0] target_o);
        logic [BP_IBTB_W-1:0] idx = pc[BP_IBTB_W:1];
        logic [31:0] tag = pc[31:BP_IBTB_W+1];
        hit_o = ibtb_valid[idx] && (ibtb_tag[idx] == tag);
        target_o = ibtb_target[idx];
    endfunction

    function void ibtb_update(input logic [31:0] pc, input logic [31:0] target);
        logic [BP_IBTB_W-1:0] idx = pc[BP_IBTB_W:1];
        ibtb_valid[idx] = 1'b1;
        ibtb_tag[idx] = pc[31:BP_IBTB_W+1];
        ibtb_target[idx] = target;
    endfunction

    // ---------------- RAS
    function void ras_update(input bit flush, input bit push, input bit pop,
                             input logic [31:0] data);
        bit [BP_RAS_D-1:0] v;
        bit [31:0] r [0:BP_RAS_D-1];
        v = ras_valid;
        for (int i = 0; i < BP_RAS_D; i++) r[i] = ras_ra[i];
        if (push) begin
            r[0] = data; v[0] = 1'b1;
            for (int i = 1; i < BP_RAS_D; i++) begin
                r[i] = ras_ra[i-1];
                v[i] = ras_valid[i-1];
            end
        end
        if (pop) begin
            for (int i = 0; i < BP_RAS_D-1; i++) begin
                r[i] = ras_ra[i+1];
                v[i] = ras_valid[i+1];
            end
            v[BP_RAS_D-1] = 1'b0;
            r[BP_RAS_D-1] = '0;
        end
        if (pop && push) begin
            v = ras_valid;
            for (int i = 0; i < BP_RAS_D; i++) r[i] = ras_ra[i];
            r[0] = data; v[0] = 1'b1;
        end
        if (flush) begin
            v = '0;
            for (int i = 0; i < BP_RAS_D; i++) r[i] = '0;
        end
        ras_valid = v;
        for (int i = 0; i < BP_RAS_D; i++) ras_ra[i] = r[i];
    endfunction

    // ---------------- BTFN
    typedef struct packed {
        bit        taken;
        bit [31:0] target;
        bit        is_branch;
    } btf_result_t;

    function btf_result_t btfn_eval(input logic [31:0] instr, input logic [31:0] pc,
                                    input bit vd, input bit bht_valid_i, input bit bht_taken_i);
        logic [31:0] imm_j, imm_b, imm_cj, imm_cb, branch_imm;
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
        instr_b_taken = (instr_b || instr_cb) && cond_taken;

        res.taken = vd && (instr_j || instr_cj || instr_b_taken);
        res.target = pc + branch_imm;
        res.is_branch = vd && (instr_j || instr_b || instr_cj || instr_cb);
        return res;
    endfunction
endclass

endpackage
