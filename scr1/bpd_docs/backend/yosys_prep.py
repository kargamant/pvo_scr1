#!/usr/bin/env python3
"""Create a temporary, Yosys-0.71-compatible copy of the pinned SCR1 RTL.

Yosys 0.71 cannot evaluate a `$clog2()` of a `parameter bit [..]` localparam and
does not support unpacked structs / struct-returning functions.  The SCR1 RTL at
the measured baseline uses both.  This script copies scr1/src into DST and
applies semantics-preserving source rewrites, ONLY in that temporary copy (the
repository RTL is never touched):

  1. scr1_hdu.svh: SCR1_HDU_DEBUGCSR_ADDR_WIDTH = 2, SCR1_HDU_PBUF_ADDR_WIDTH = 3
     (values of $clog2(0x004) and $clog2(8)); the constants are unchanged.
  2. scr1_search_ms1.svh / scr1_ipic.sv: search helper structs become equal-width
     packed vectors {vd, idx}; the same fields and logic are used.
  3. scr1_search_ms1.svh / scr1_ipic.sv: unpacked structs -> packed where kept.

These are tool-compatibility shims, not RTL changes.  Every rewrite asserts the
expected original text is present, so a changed RTL baseline fails loudly.

Usage: yosys_prep.py <repo_scr1_src> <arch_custom.svh> <dst_dir>
"""
import os
import re
import shutil
import sys

SEARCH_MS1 = r'''/// Copyright by Syntacore LLC (c) 2016-2021. See LICENSE for details
/// @file       <scr1_search_ms1.svh>
/// @brief      Most significant one search function
// YOSYS-COMPAT COPY (see scr1/bpd_docs/backend/yosys_prep.py): search helpers
// return packed {vd, idx} vectors instead of unpacked structs; logic unchanged.

`ifndef SCR1_SEARCH_MS1_SVH
`define SCR1_SEARCH_MS1_SVH

// {vd, idx} vectors replace type_scr1_search_one_2_s / _32_s.

function automatic logic [1:0] scr1_lead_zeros_cnt_2(
    input   logic [1:0]     din
);
    logic [1:0] tmp;
begin
    tmp = {|din, ~din[1]};
    scr1_lead_zeros_cnt_2 = tmp;
end
endfunction : scr1_lead_zeros_cnt_2

function automatic logic [4:0] scr1_lead_zeros_cnt_32(
    input   logic [31:0]    din
);
begin
    logic [15:0]    stage1_vd;
    logic [7:0]     stage2_vd;
    logic [3:0]     stage3_vd;
    logic [1:0]     stage4_vd;

    logic           stage1_idx [15:0];
    logic [1:0]     stage2_idx [7:0];
    logic [2:0]     stage3_idx [3:0];
    logic [3:0]     stage4_idx [1:0];
    logic [1:0]     tmp;
    logic [4:0]     res;

    // Stage 1
    for (int unsigned i=0; i<16; ++i) begin
        tmp = scr1_lead_zeros_cnt_2(din[(i+1)*2-1-:2]);
        stage1_vd[i]  = tmp[1];
        stage1_idx[i] = tmp[0];
    end

    // Stage 2
    for (int unsigned i=0; i<8; ++i) begin
        tmp = scr1_lead_zeros_cnt_2(stage1_vd[(i+1)*2-1-:2]);
        stage2_vd[i]  = tmp[1];
        stage2_idx[i] = (tmp[0]) ? {tmp[0], stage1_idx[2*i]} : {tmp[0], stage1_idx[2*i+1]};
    end

    // Stage 3
    for (int unsigned i=0; i<4; ++i) begin
        tmp = scr1_lead_zeros_cnt_2(stage2_vd[(i+1)*2-1-:2]);
        stage3_vd[i]  = tmp[1];
        stage3_idx[i] = (tmp[0]) ? {tmp[0], stage2_idx[2*i]} : {tmp[0], stage2_idx[2*i+1]};
    end

    // Stage 4
    for (int unsigned i=0; i<2; ++i) begin
        tmp = scr1_lead_zeros_cnt_2(stage3_vd[(i+1)*2-1-:2]);
        stage4_vd[i]  = tmp[1];
        stage4_idx[i] = (tmp[0]) ? {tmp[0], stage3_idx[2*i]} : {tmp[0], stage3_idx[2*i+1]};
    end

    // Stage 5
    res = (stage4_vd[1]) ? {1'b0, stage4_idx[1]} : {1'b1, stage4_idx[0]};

    scr1_lead_zeros_cnt_32 = res;
end
endfunction : scr1_lead_zeros_cnt_32

`endif // SCR1_SEARCH_MS1_SVH
'''

IPIC_FUNCS = r'''// YOSYS-COMPAT COPY (see scr1/bpd_docs/backend/yosys_prep.py): the two search
// helpers return packed {vd, idx} vectors; the original unchecked structs are
// gone, the two packed CSR structs are kept, the search logic is unchanged.
typedef struct packed {
    logic                                   ip;
    logic                                   ie;
    logic                                   im;
    logic                                   inv;
    logic                                   isv;
    logic   [SCR1_IRQ_LINES_WIDTH-1:0]      line;
} type_scr1_icsr_m_s;

typedef struct packed {
    logic                                   ip;
    logic                                   ie;
} type_scr1_cicsr_s;

//-------------------------------------------------------------------------------
// Local functions declaration
//-------------------------------------------------------------------------------

function automatic logic [1:0] scr1_search_one_2(
    input   logic   [1:0] din
);
    logic [1:0] tmp;
begin
    tmp = {|din, ~din[0]};
    scr1_search_one_2 = tmp;
end
endfunction : scr1_search_one_2

function automatic logic [SCR1_IRQ_IDX_WIDTH:0] scr1_search_one_16(
    input   logic [15:0]    din
);
begin
    logic [7:0]         stage1_vd;
    logic [3:0]         stage2_vd;
    logic [1:0]         stage3_vd;

    logic               stage1_idx [7:0];
    logic [1:0]         stage2_idx [3:0];
    logic [2:0]         stage3_idx [1:0];
    logic [1:0]         tmp;
    logic [SCR1_IRQ_IDX_WIDTH:0] result;

    // Stage 1
    for (int unsigned i=0; i<8; ++i) begin
        tmp = scr1_search_one_2(din[(i+1)*2-1-:2]);
        stage1_vd[i]  = tmp[1];
        stage1_idx[i] = tmp[0];
    end

    // Stage 2
    for (int unsigned i=0; i<4; ++i) begin
        tmp = scr1_search_one_2(stage1_vd[(i+1)*2-1-:2]);
        stage2_vd[i]  = tmp[1];
        stage2_idx[i] = (~tmp[0]) ? {tmp[0], stage1_idx[2*i]} : {tmp[0], stage1_idx[2*i+1]};
    end

    // Stage 3
    for (int unsigned i=0; i<2; ++i) begin
        tmp = scr1_search_one_2(stage2_vd[(i+1)*2-1-:2]);
        stage3_vd[i]  = tmp[1];
        stage3_idx[i] = (~tmp[0]) ? {tmp[0], stage2_idx[2*i]} : {tmp[0], stage2_idx[2*i+1]};
    end

    // Stage 4
    result[SCR1_IRQ_IDX_WIDTH]     = |stage3_vd;
    result[SCR1_IRQ_IDX_WIDTH-1:0] = (stage3_vd[0]) ? {1'b0, stage3_idx[0]} : {1'b1, stage3_idx[1]};

    scr1_search_one_16 = result;
end
endfunction : scr1_search_one_16
'''


def replace_once(text, old, new, what):
    n = text.count(old)
    if n != 1:
        raise SystemExit(f"yosys_prep: expected exactly 1 occurrence of {what}, found {n}")
    return text.replace(old, new)


def main():
    if len(sys.argv) != 4:
        raise SystemExit("usage: yosys_prep.py <repo_scr1_src> <arch_custom.svh> <dst_dir>")
    src, custom_svh, dst = map(os.path.abspath, sys.argv[1:])
    if os.path.exists(dst):
        shutil.rmtree(dst)
    shutil.copytree(src, dst)
    # the FPGA target's custom architecture header (same one the board uses)
    shutil.copy2(custom_svh, os.path.join(dst, "includes", "scr1_arch_custom.svh"))

    # 1. $clog2 of a parameter vector: replace with the known constants.
    p = os.path.join(dst, "includes", "scr1_hdu.svh")
    t = open(p, encoding="utf-8", errors="surrogateescape").read()
    t = replace_once(
        t,
        "localparam int unsigned SCR1_HDU_DEBUGCSR_ADDR_WIDTH     = $clog2(SCR1_HDU_DEBUGCSR_ADDR_SPAN);",
        "localparam int unsigned SCR1_HDU_DEBUGCSR_ADDR_WIDTH     = 2; // YOSYS-COMPAT: $clog2(0x004)",
        "hdu DEBUGCSR ADDR_WIDTH")
    t = replace_once(
        t,
        "localparam int unsigned SCR1_HDU_PBUF_ADDR_WIDTH         = $clog2(SCR1_HDU_PBUF_ADDR_SPAN);",
        "localparam int unsigned SCR1_HDU_PBUF_ADDR_WIDTH         = 3; // YOSYS-COMPAT: $clog2(8)",
        "hdu PBUF ADDR_WIDTH")
    open(p, "w", encoding="utf-8", errors="surrogateescape").write(t)

    # 2. search_ms1.svh helper functions -> packed {vd, idx} vectors.
    p = os.path.join(dst, "includes", "scr1_search_ms1.svh")
    open(p, "w", encoding="utf-8").write(SEARCH_MS1)

    # 3. ipic.sv search functions + their two result signals.
    p = os.path.join(dst, "core", "pipeline", "scr1_ipic.sv")
    t = open(p, encoding="utf-8", errors="surrogateescape").read()
    start_marker = "typedef struct {\n    logic                                   vd;\n    logic                                   idx;\n} type_scr1_search_one_2_s;"
    end_marker = "endfunction : scr1_search_one_16"
    i = t.find(start_marker)
    j = t.find(end_marker)
    if i < 0 or j < 0 or j < i:
        raise SystemExit("yosys_prep: ipic function block not found")
    j += len(end_marker)
    t = t[:i] + IPIC_FUNCS.rstrip("\n") + t[j:]
    t = replace_once(t,
        "type_scr1_search_one_16_s               irr_priority;",
        "logic [SCR1_IRQ_IDX_WIDTH:0]            irr_priority; // YOSYS-COMPAT {vd,idx}",
        "irr_priority decl")
    t = replace_once(t,
        "type_scr1_search_one_16_s               isvr_priority_eoi;",
        "logic [SCR1_IRQ_IDX_WIDTH:0]            isvr_priority_eoi; // YOSYS-COMPAT {vd,idx}",
        "isvr_priority_eoi decl")
    t = replace_once(t, "assign irq_req_vd          = irr_priority.vd;",
                     "assign irq_req_vd          = irr_priority[SCR1_IRQ_IDX_WIDTH];", "irq_req_vd")
    t = replace_once(t, "assign irq_req_idx         = irr_priority.idx;",
                     "assign irq_req_idx         = irr_priority[SCR1_IRQ_IDX_WIDTH-1:0];", "irq_req_idx")
    t = replace_once(t, "assign irq_eoi_req_vd      = isvr_priority_eoi.vd;",
                     "assign irq_eoi_req_vd      = isvr_priority_eoi[SCR1_IRQ_IDX_WIDTH];", "irq_eoi_req_vd")
    t = replace_once(t, "assign irq_eoi_req_idx     = isvr_priority_eoi.idx;",
                     "assign irq_eoi_req_idx     = isvr_priority_eoi[SCR1_IRQ_IDX_WIDTH-1:0];", "irq_eoi_req_idx")
    open(p, "w", encoding="utf-8", errors="surrogateescape").write(t)

    # 3b. Yosys does not accept SystemVerilog array assignment patterns
    #     ('{...}); replace reset patterns with equivalent per-element loops.
    p = os.path.join(dst, "core", "pipeline", "scr1_pipe_ifu.sv")
    t = open(p, encoding="utf-8", errors="surrogateescape").read()
    ifu_pat = {
        "q_data":  ("q_data  <= '{SCR1_IFU_Q_SIZE_HALF{'0}};",
                    "for (int yq_data = 0; yq_data < SCR1_IFU_Q_SIZE_HALF; yq_data++) q_data[yq_data] <= '0; // YOSYS-COMPAT"),
        "q_err":   ("q_err   <= '{SCR1_IFU_Q_SIZE_HALF{1'b0}};",
                    "for (int yq_err = 0; yq_err < SCR1_IFU_Q_SIZE_HALF; yq_err++) q_err[yq_err] <= 1'b0; // YOSYS-COMPAT"),
        "q_steered": ("q_steered <= '{SCR1_IFU_Q_SIZE_HALF{1'b0}};",
                    "for (int yq_st = 0; yq_st < SCR1_IFU_Q_SIZE_HALF; yq_st++) q_steered[yq_st] <= 1'b0; // YOSYS-COMPAT"),
        "q_steered_rvclo": ("q_steered_rvclo <= '{SCR1_IFU_Q_SIZE_HALF{1'b0}};",
                    "for (int yq_sr = 0; yq_sr < SCR1_IFU_Q_SIZE_HALF; yq_sr++) q_steered_rvclo[yq_sr] <= 1'b0; // YOSYS-COMPAT"),
        "q_steered_straddle": ("q_steered_straddle <= '{SCR1_IFU_Q_SIZE_HALF{1'b0}};",
                    "for (int yq_ss = 0; yq_ss < SCR1_IFU_Q_SIZE_HALF; yq_ss++) q_steered_straddle[yq_ss] <= 1'b0; // YOSYS-COMPAT"),
    }
    for _k, (old, new) in ifu_pat.items():
        t = replace_once(t, old, new, "ifu reset " + _k)
    open(p, "w", encoding="utf-8", errors="surrogateescape").write(t)

    p = os.path.join(dst, "core", "pipeline", "scr1_pipe_mprf.sv")
    t = open(p, encoding="utf-8", errors="surrogateescape").read()
    t = replace_once(t, "mprf_int <= '{default: '0};",
                     "for (int yq_i = 1; yq_i < `SCR1_MPRF_SIZE; yq_i++) mprf_int[yq_i] <= '0; // YOSYS-COMPAT",
                     "mprf reset")
    open(p, "w", encoding="utf-8", errors="surrogateescape").write(t)

    # 3c. Yosys cannot evaluate $bits(<type>); use the known widths of the two
    #     packed SCU structs (dr = 4+2+2 = 8 bits; status = 4 bits).
    p = os.path.join(dst, "core", "scr1_scu.sv")
    t = open(p, encoding="utf-8", errors="surrogateescape").read()
    t = replace_once(t, "$bits(type_scr1_scu_sysctrl_dr_s)", "8", "scu dr $bits(type)")
    t = replace_once(t, "$bits(type_scr1_scu_sysctrl_status_reg_s)", "4", "scu status $bits(type)")
    open(p, "w", encoding="utf-8", errors="surrogateescape").write(t)

    # 3d. Yosys does not support `return <expr>;`; assign to the function name.
    p = os.path.join(dst, "top", "scr1_mem_axi.sv")
    t = open(p, encoding="utf-8", errors="surrogateescape").read()
    t = replace_once(t, "    return axsize;", "    width2axsize = axsize; // YOSYS-COMPAT", "mem_axi return")
    open(p, "w", encoding="utf-8", errors="surrogateescape").write(t)

    # 3e. Yosys rejects a module-local localparam that shadows a $unit enum item
    #     (scr1_pipe_bpred re-declares SCR1_OPCODE_BRANCH/SCR1_OPCODE_JAL).
    #     Rename those two constants inside bpred only; values unchanged.
    p = os.path.join(dst, "core", "pipeline", "scr1_pipe_bpred.sv")
    t = open(p, encoding="utf-8", errors="surrogateescape").read()
    t = t.replace("SCR1_OPCODE_BRANCH", "SCR1_BP_OPCODE_BRANCH")
    t = t.replace("SCR1_OPCODE_JAL", "SCR1_BP_OPCODE_JAL")
    open(p, "w", encoding="utf-8", errors="surrogateescape").write(t)

    # 3f. Yosys cannot constant-fold arithmetic in $unit-scope parameters used
    #     as range bounds; substitute the three dm.svh widths (31-24=7,
    #     22-20=2, 10-8=2).
    p = os.path.join(dst, "includes", "scr1_dm.svh")
    t = open(p, encoding="utf-8", errors="surrogateescape").read()
    t = replace_once(t,
        "parameter SCR1_DBG_COMMAND_TYPE_WDTH               = SCR1_DBG_COMMAND_TYPE_HI\n                                                   - SCR1_DBG_COMMAND_TYPE_LO;",
        "parameter SCR1_DBG_COMMAND_TYPE_WDTH               = 7; // YOSYS-COMPAT: 31-24", "dm COMMAND_TYPE_WDTH")
    t = replace_once(t,
        "parameter SCR1_DBG_COMMAND_ACCESSREG_SIZE_WDTH     = SCR1_DBG_COMMAND_ACCESSREG_SIZE_HI\n                                                   - SCR1_DBG_COMMAND_ACCESSREG_SIZE_LO;",
        "parameter SCR1_DBG_COMMAND_ACCESSREG_SIZE_WDTH     = 2; // YOSYS-COMPAT: 22-20", "dm ACCESSREG_SIZE_WDTH")
    t = replace_once(t,
        "parameter SCR1_DBG_ABSTRACTCS_CMDERR_WDTH          = SCR1_DBG_ABSTRACTCS_CMDERR_HI\n                                                   - SCR1_DBG_ABSTRACTCS_CMDERR_LO;",
        "parameter SCR1_DBG_ABSTRACTCS_CMDERR_WDTH          = 2; // YOSYS-COMPAT: 10-8", "dm CMDERR_WDTH")
    open(p, "w", encoding="utf-8", errors="surrogateescape").write(t)

    # 3g. Yosys rejects a size-less `logic'(...)` inner cast and arithmetic cast
    #     sizes in scr1_dm.sv; simplify to the equivalent enum cast / literal 3'.
    p = os.path.join(dst, "core", "scr1_dm.sv")
    t = open(p, encoding="utf-8", errors="surrogateescape").read()
    t = t.replace("(SCR1_DBG_ABSTRACTCS_CMDERR_WDTH+1)'", "3'")
    t = replace_once(t,
        "abstractcs_cmderr_next = type_scr1_abs_err_e'(logic'(abstractcs_cmderr_ff)\n"
        "                                       & (~dmi2dm_wdata_i[SCR1_DBG_ABSTRACTCS_CMDERR_HI:\n"
        "                                                          SCR1_DBG_ABSTRACTCS_CMDERR_LO]));",
        "abstractcs_cmderr_next = type_scr1_abs_err_e'(abstractcs_cmderr_ff\n"
        "                                       & (~dmi2dm_wdata_i[SCR1_DBG_ABSTRACTCS_CMDERR_HI:\n"
        "                                                          SCR1_DBG_ABSTRACTCS_CMDERR_LO])); // YOSYS-COMPAT",
        "dm cmderr cast")
    open(p, "w", encoding="utf-8", errors="surrogateescape").write(t)

    # 3h. Yosys does not accept the `bit'(param)` cast in scr1_mem_axi.sv; the
    #     parameter is already 1 bit, so use it directly.
    p = os.path.join(dst, "top", "scr1_mem_axi.sv")
    t = open(p, encoding="utf-8", errors="surrogateescape").read()
    t = t.replace("bit'(SCR1_AXI_REQ_BP)", "SCR1_AXI_REQ_BP")
    open(p, "w", encoding="utf-8", errors="surrogateescape").write(t)

    # 3i. Yosys mis-handles arrays of packed structs in scr1_pipe_ras.sv
    #     (assigning stack_d = stack_q leaves fields unassigned -> false latch).
    #     Use an equal-content packed [depth][valid,ra] vector instead.
    ras_file = os.path.join(dst, "core", "pipeline", "scr1_pipe_ras.sv")
    open(ras_file, "w", encoding="utf-8").write("""/// @file       <scr1_pipe_ras.sv>
/// @brief      Return Address Stack (RAS) for return target prediction
///
/// YOSYS-COMPAT COPY (see scr1/bpd_docs/backend/yosys_prep.py): the unpacked
/// struct array is replaced by separate valid/ra arrays with equivalent
/// push/pop/flush logic (also avoids a false latch in Yosys 0.71).

`include "scr1_arch_description.svh"

module scr1_pipe_ras #(
    parameter int unsigned SCR1_RAS_DEPTH = 4
) (
    input   logic                       clk,
    input   logic                       rst_n,
    input   logic                       ras_flush_i,    // clear the whole stack
    input   logic                       ras_push_i,     // call:   push ras_data_i
    input   logic                       ras_pop_i,      // return: pop the top
    input   logic [`SCR1_XLEN-1:0]      ras_data_i,     // return address to push
    output  logic                       ras_valid_o,    // top entry is valid
    output  logic [`SCR1_XLEN-1:0]      ras_data_o      // top entry (predicted return target)
);

logic [SCR1_RAS_DEPTH-1:0]          stack_q_valid;
logic [SCR1_RAS_DEPTH-1:0]          stack_d_valid;
logic [`SCR1_XLEN-1:0]              stack_q_ra [SCR1_RAS_DEPTH-1:0];
logic [`SCR1_XLEN-1:0]              stack_d_ra [SCR1_RAS_DEPTH-1:0];
integer i;

// Current top of stack is the prediction
assign ras_valid_o = stack_q_valid[0];
assign ras_data_o  = stack_q_ra[0];

always_comb begin
    stack_d_valid = stack_q_valid;
    for (i = 0; i < SCR1_RAS_DEPTH; i = i + 1)
        stack_d_ra[i] = stack_q_ra[i];

    if (ras_push_i) begin
        stack_d_ra[0]    = ras_data_i;
        stack_d_valid[0] = 1'b1;
        for (i = 1; i < SCR1_RAS_DEPTH; i = i + 1) begin
            stack_d_ra[i]    = stack_q_ra[i-1];
            stack_d_valid[i] = stack_q_valid[i-1];
        end
    end

    if (ras_pop_i) begin
        for (i = 0; i < SCR1_RAS_DEPTH-1; i = i + 1) begin
            stack_d_ra[i]    = stack_q_ra[i+1];
            stack_d_valid[i] = stack_q_valid[i+1];
        end
        stack_d_valid[SCR1_RAS_DEPTH-1] = 1'b0;
        stack_d_ra[SCR1_RAS_DEPTH-1]    = '0;
    end

    // Simultaneous pop+push: replace the top
    if (ras_pop_i && ras_push_i) begin
        stack_d_valid = stack_q_valid;
        for (i = 0; i < SCR1_RAS_DEPTH; i = i + 1)
            stack_d_ra[i] = stack_q_ra[i];
        stack_d_ra[0]    = ras_data_i;
        stack_d_valid[0] = 1'b1;
    end

    // Flush (highest priority)
    if (ras_flush_i) begin
        stack_d_valid = '0;
        for (i = 0; i < SCR1_RAS_DEPTH; i = i + 1)
            stack_d_ra[i] = '0;
    end
end

always_ff @(posedge clk, negedge rst_n) begin
    if (~rst_n) begin
        stack_q_valid <= '0;
        for (i = 0; i < SCR1_RAS_DEPTH; i = i + 1)
            stack_q_ra[i] <= '0;
    end else begin
        stack_q_valid <= stack_d_valid;
        for (i = 0; i < SCR1_RAS_DEPTH; i = i + 1)
            stack_q_ra[i] <= stack_d_ra[i];
    end
end

endmodule
""")

    # 3j. Yosys 0.33 (native ABC-capable build) does not support 2-D packed
    #     arrays; use unpacked arrays of equal content (Yosys 0.71 accepts them).
    p = os.path.join(dst, "core", "pipeline", "scr1_pipe_tdu.sv")
    t = open(p, encoding="utf-8", errors="surrogateescape").read()
    t = replace_once(t,
        "logic [MTRIG_NUM-1:0] [SCR1_TDU_DATA_W-1:0]     csr_tdata2_ff;",
        "logic [SCR1_TDU_DATA_W-1:0]                     csr_tdata2_ff [MTRIG_NUM]; // YOSYS-COMPAT",
        "tdu csr_tdata2_ff decl")
    open(p, "w", encoding="utf-8", errors="surrogateescape").write(t)

    p = os.path.join(dst, "core", "pipeline", "scr1_pipe_bht.sv")
    t = open(p, encoding="utf-8", errors="surrogateescape").read()
    t = replace_once(t,
        "logic [SCR1_BHT_SIZE-1:0][1:0]   sat_q;",
        "logic [1:0]                      sat_q [SCR1_BHT_SIZE]; // YOSYS-COMPAT",
        "bht sat_q decl")
    t = replace_once(t,
        "        sat_q   <= '0;",
        "        for (int yq_s = 0; yq_s < SCR1_BHT_SIZE; yq_s = yq_s + 1) sat_q[yq_s] <= 2'b00; // YOSYS-COMPAT",
        "bht sat_q reset")
    open(p, "w", encoding="utf-8", errors="surrogateescape").write(t)

    # 4. Yosys does not accept named end labels (`endfunction : name`, etc.).
    for root, _dirs, files in os.walk(dst):
        for fn in files:
            if not fn.endswith((".sv", ".svh")):
                continue
            p = os.path.join(root, fn)
            t = open(p, encoding="utf-8", errors="surrogateescape").read()
            t2 = re.sub(r"\b(endfunction|endmodule|endgenerate|endpackage)\s*:\s*\w+", r"\1", t)
            # Yosys 0.33 does not accept prefix ++ in for loops.
            t2 = re.sub(r"\+\+(\w+)", r"\1 = \1 + 1", t2)
            # Yosys 0.33 does not accept user-type casts `type_foo'(expr)`;
            # the types are packed vectors, so `(expr)` is equivalent.
            t2 = re.sub(r"\btype_[A-Za-z0-9_]+'(?=\()", "", t2)
            if t2 != t:
                open(p, "w", encoding="utf-8", errors="surrogateescape").write(t2)

    print(f"yosys_prep: wrote Yosys-compatible RTL copy to {dst}")


if __name__ == "__main__":
    main()
