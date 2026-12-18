#!/usr/bin/env python3
"""Prepare read-only copies of the committed RTL for the formal harness.

The original RTL in scr1/src/** is never modified.  This script copies the
needed files into a temporary work directory and applies only these
representation-level transforms (each replacement is asserted to match
exactly once; the diff is shown/logged by run_formal.sh):

  bht   : unchanged
  btb   : unpacked register arrays -> packed arrays (same element semantics,
          needed so the observation taps can be connected after Yosys flatten)
  ibtb  : unpacked register arrays -> packed arrays (same as btb)
  ras   : packed-struct array -> two packed vectors (valid/ra); a pure
          flattening of the same stack logic because Yosys 0.71 cannot
          elaborate member access on arrays of packed structs
  ras_inc: copy of the architecture include with the *unit-scope* parameter
          `SCR1_RAS_DEPTH` removed (commented out).  Yosys 0.71 resolves the
          identifier `SCR1_RAS_DEPTH` inside scr1_pipe_ras to the
          compilation-unit parameter from the include (default 4) and ignores
          the module's own parameter of the same name, so `chparam -set
          SCR1_RAS_DEPTH N` silently kept the DUT at depth 4 while the
          harness model used depth N (root cause of the P_DEPTH=2 FAIL; see
          REPORT.md section 6).  Only the RAS build uses this include copy;
          no other module references the unit-scope parameter.  The module
          source, its parameter and the stack logic are untouched.
  ifu   : unpacked queue/steer flag arrays -> packed arrays; assignment
          patterns to '0 (needed by the integration harness, Yosys 0.71 cannot
          write member access on unpacked arrays)
  ifu_inc: configuration copy of the architecture include for the integration
          harness with small alias-friendly predictor tables (BHT 16, BTB 8,
          IBTB 8; RAS stays 4).  Only the four *unit-scope* config parameters
          used by scr1_pipe_ifu are changed; no RTL logic is touched.
  search_ms1: copy of scr1_search_ms1.svh (pulled in by scr1_pipe_ialu.sv)
          with Yosys-0.71-unsupported syntax rewritten representationally:
          unpacked helper-local arrays -> packed, unpacked helper structs ->
          packed, `return X;` -> function-name assignment, and `endfunction :
          name` labels dropped.  The two helper functions are dead code in
          this build (never called by scr1_pipe_ialu.sv or any other file);
          their semantics are preserved verbatim.  Required only for the EXU
          harness (scr1_pipe_ialu.sv is compiled there).

All transforms are non-behavioural representation changes; no logic,
condition, priority, or width is altered.
"""
import sys, os, shutil

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", ".."))

def replace_once(s, old, new, label):
    n = s.count(old)
    if n != 1:
        raise SystemExit(f"rtl_prepare: pattern for {label} matched {n} times (expected 1)")
    return s.replace(old, new)

def prep_btb(src, dst):
    s = open(src).read()
    s = replace_once(s,
        "logic [SCR1_BTB_TAG_W-1:0]          tag_q    [SCR1_BTB_SIZE];",
        "logic [SCR1_BTB_SIZE-1:0][SCR1_BTB_TAG_W-1:0] tag_q;", "btb.tag_q")
    s = replace_once(s,
        "logic [`SCR1_XLEN-1:0]              target_q [SCR1_BTB_SIZE];",
        "logic [SCR1_BTB_SIZE-1:0][`SCR1_XLEN-1:0] target_q;", "btb.target_q")
    s = replace_once(s,
        "logic [SCR1_BP_BHT_IDX_W-1:0]       bht_index_q [SCR1_BTB_SIZE];",
        "logic [SCR1_BTB_SIZE-1:0][SCR1_BP_BHT_IDX_W-1:0] bht_index_q;", "btb.bht_index_q")
    open(dst, "w").write(s)

def prep_ibtb(src, dst):
    s = open(src).read()
    s = replace_once(s,
        "logic [SCR1_IBTB_TAG_W-1:0]         tag_q    [SCR1_IBTB_SIZE];",
        "logic [SCR1_IBTB_SIZE-1:0][SCR1_IBTB_TAG_W-1:0] tag_q;", "ibtb.tag_q")
    s = replace_once(s,
        "logic [`SCR1_XLEN-1:0]              target_q [SCR1_IBTB_SIZE];",
        "logic [SCR1_IBTB_SIZE-1:0][`SCR1_XLEN-1:0] target_q;", "ibtb.target_q")
    open(dst, "w").write(s)

def prep_ras(src, dst):
    s = open(src).read()
    reps = [
        ("type_scr1_ras_entry_s [SCR1_RAS_DEPTH-1:0] stack_q;",
         "logic [SCR1_RAS_DEPTH-1:0] stack_q_valid;\nlogic [SCR1_RAS_DEPTH-1:0][`SCR1_XLEN-1:0] stack_q_ra;"),
        ("type_scr1_ras_entry_s [SCR1_RAS_DEPTH-1:0] stack_d;",
         "logic [SCR1_RAS_DEPTH-1:0] stack_d_valid;\nlogic [SCR1_RAS_DEPTH-1:0][`SCR1_XLEN-1:0] stack_d_ra;"),
        ("stack_q[0].valid", "stack_q_valid[0]"),
        ("stack_q[0].ra", "stack_q_ra[0]"),
        ("    stack_d = stack_q;", "    stack_d_valid = stack_q_valid;\n    stack_d_ra = stack_q_ra;"),
        ("stack_d[0].ra                       = ras_data_i;", "stack_d_ra[0] = ras_data_i;"),
        ("stack_d[0].valid                    = 1'b1;", "stack_d_valid[0] = 1'b1;"),
        ("stack_d[SCR1_RAS_DEPTH-1:1]         = stack_q[SCR1_RAS_DEPTH-2:0];",
         "stack_d_valid[SCR1_RAS_DEPTH-1:1] = stack_q_valid[SCR1_RAS_DEPTH-2:0];\n        stack_d_ra[SCR1_RAS_DEPTH-1:1]    = stack_q_ra[SCR1_RAS_DEPTH-2:0];"),
        ("stack_d[SCR1_RAS_DEPTH-2:0]         = stack_q[SCR1_RAS_DEPTH-1:1];",
         "stack_d_valid[SCR1_RAS_DEPTH-2:0] = stack_q_valid[SCR1_RAS_DEPTH-1:1];\n        stack_d_ra[SCR1_RAS_DEPTH-2:0]    = stack_q_ra[SCR1_RAS_DEPTH-1:1];"),
        ("stack_d[SCR1_RAS_DEPTH-1].valid     = 1'b0;", "stack_d_valid[SCR1_RAS_DEPTH-1] = 1'b0;"),
        ("stack_d[SCR1_RAS_DEPTH-1].ra        = '0;", "stack_d_ra[SCR1_RAS_DEPTH-1] = '0;"),
        ("        stack_d          = stack_q;", "        stack_d_valid = stack_q_valid;\n        stack_d_ra = stack_q_ra;"),
        ("stack_d[0].ra    = ras_data_i;", "stack_d_ra[0] = ras_data_i;"),
        ("stack_d[0].valid = 1'b1;", "stack_d_valid[0] = 1'b1;"),
        ("        stack_d = '0;", "        stack_d_valid = '0;\n        stack_d_ra = '0;"),
        ("        stack_q <= '0;", "        stack_q_valid <= '0;\n        stack_q_ra <= '0;"),
        ("        stack_q <= stack_d;", "        stack_q_valid <= stack_d_valid;\n        stack_q_ra <= stack_d_ra;"),
    ]
    for i, (old, new) in enumerate(reps):
        s = replace_once(s, old, new, f"ras.{i}")
    if "type_scr1_ras_entry_s" in s and "type_scr1_ras_entry_s;" in s:
        pass
    open(dst, "w").write(s)

def prep_ras_inc(src, dst):
    """Remove the unit-scope SCR1_RAS_DEPTH parameter from the include copy.

    Yosys 0.71 binds SCR1_RAS_DEPTH inside scr1_pipe_ras to this
    compilation-unit parameter instead of the module parameter, which makes
    chparam on the module a no-op.  The module's own parameter then takes
    effect (as in any standard SV tool).  Representation-only.
    """
    s = open(src).read()
    old = "parameter int unsigned SCR1_RAS_DEPTH = 4;   // RAS depth\n"
    new = ("// FORMAL PREP: unit-scope SCR1_RAS_DEPTH removed; it shadows the\n"
           "// scr1_pipe_ras module parameter of the same name in Yosys 0.71.\n")
    s = replace_once(s, old, new, "ras_inc.SCR1_RAS_DEPTH")
    open(dst, "w").write(s)

def prep_ifu(src, dst):
    s = open(src).read()
    reps = [
        ("logic [`SCR1_IMEM_DWIDTH/2-1:0]     q_data  [SCR1_IFU_Q_SIZE_HALF];",
         "logic [SCR1_IFU_Q_SIZE_HALF-1:0][`SCR1_IMEM_DWIDTH/2-1:0] q_data;"),
        ("logic                               q_err   [SCR1_IFU_Q_SIZE_HALF];",
         "logic [SCR1_IFU_Q_SIZE_HALF-1:0] q_err;"),
        ("logic                               q_steered [SCR1_IFU_Q_SIZE_HALF];",
         "logic [SCR1_IFU_Q_SIZE_HALF-1:0] q_steered;"),
        ("logic                               q_steered_rvclo [SCR1_IFU_Q_SIZE_HALF];",
         "logic [SCR1_IFU_Q_SIZE_HALF-1:0] q_steered_rvclo;"),
        ("logic                               q_steered_straddle [SCR1_IFU_Q_SIZE_HALF];",
         "logic [SCR1_IFU_Q_SIZE_HALF-1:0] q_steered_straddle;"),
        ("logic                               steer_fifo [SCR1_STEER_FIFO_DEPTH];",
         "logic [SCR1_STEER_FIFO_DEPTH-1:0] steer_fifo;"),
        ("logic                               steer_fifo_unal [SCR1_STEER_FIFO_DEPTH];",
         "logic [SCR1_STEER_FIFO_DEPTH-1:0] steer_fifo_unal;"),
        ("logic                               steer_fifo_rvclo [SCR1_STEER_FIFO_DEPTH];",
         "logic [SCR1_STEER_FIFO_DEPTH-1:0] steer_fifo_rvclo;"),
        ("logic                               steer_fifo_straddle [SCR1_STEER_FIFO_DEPTH];",
         "logic [SCR1_STEER_FIFO_DEPTH-1:0] steer_fifo_straddle;"),
        ("logic                               steer_fifo_straddle_tgt_unal [SCR1_STEER_FIFO_DEPTH];",
         "logic [SCR1_STEER_FIFO_DEPTH-1:0] steer_fifo_straddle_tgt_unal;"),
        ("q_data  <= '{SCR1_IFU_Q_SIZE_HALF{'0}};", "q_data  <= '0;"),
        ("q_err   <= '{SCR1_IFU_Q_SIZE_HALF{1'b0}};", "q_err   <= '0;"),
        ("q_steered <= '{SCR1_IFU_Q_SIZE_HALF{1'b0}};", "q_steered <= '0;"),
        ("q_steered_rvclo <= '{SCR1_IFU_Q_SIZE_HALF{1'b0}};", "q_steered_rvclo <= '0;"),
        ("q_steered_straddle <= '{SCR1_IFU_Q_SIZE_HALF{1'b0}};", "q_steered_straddle <= '0;"),
    ]
    for i, (old, new) in enumerate(reps):
        s = replace_once(s, old, new, f"ifu.{i}")
    open(dst, "w").write(s)

def prep_ifu_inc(src, dst):
    """Small-config include copy for the IFU integration harness.

    The IFU instantiates BHT/BTB/IBTB with the *unit-scope* table sizes from the
    include; a small alias-friendly configuration keeps the bounded integration
    proof tractable (same configuration family as the leaf proofs).  RAS depth
    stays at its default 4.  Configuration-only.
    """
    s = open(src).read()
    reps = [
        ("parameter int unsigned SCR1_BP_BHT_SIZE  = 1024;",
         "parameter int unsigned SCR1_BP_BHT_SIZE  = 16;  // FORMAL PREP: small config"),
        ("parameter int unsigned SCR1_BP_BTB_SIZE  = 256;",
         "parameter int unsigned SCR1_BP_BTB_SIZE  = 8;   // FORMAL PREP: small config"),
        ("parameter int unsigned SCR1_BP_IBTB_SIZE  = 64;",
         "parameter int unsigned SCR1_BP_IBTB_SIZE  = 8;  // FORMAL PREP: small config"),
    ]
    for old, new in reps:
        s = replace_once(s, old, new, "ifu_inc:" + old.split("=")[0].strip())
    open(dst, "w").write(s)

def prep_search_ms1(src, dst):
    """Yosys-0.71 syntax-only rewrite of the (dead) search_ms1 helper include.

    scr1_pipe_ialu.sv includes scr1_search_ms1.svh, but never calls either
    helper function.  Yosys 0.71 nevertheless parses the include and rejects
    unpacked structs/arrays, `return` inside functions, and `endfunction :
    label`.  The rewrites below are representation-only (packed containers,
    function-name assignment, label removal) and preserve the helper
    semantics; no RTL taken from this include contributes to the EXU logic.
    """
    s = open(src).read()
    reps = [
        ("typedef struct {\n    logic       vd;\n    logic       idx;\n} type_scr1_search_one_2_s;",
         "typedef struct packed {\n    logic       vd;\n    logic       idx;\n} type_scr1_search_one_2_s;", "search_ms1.struct2"),
        ("typedef struct {\n    logic           vd;\n    logic [4:0]     idx;\n} type_scr1_search_one_32_s;",
         "typedef struct packed {\n    logic           vd;\n    logic [4:0]     idx;\n} type_scr1_search_one_32_s;", "search_ms1.struct32"),
        ("logic           stage1_idx [15:0];", "logic [15:0]    stage1_idx;", "search_ms1.stage1_idx"),
        ("logic [1:0]     stage2_idx [7:0];", "logic [7:0][1:0] stage2_idx;", "search_ms1.stage2_idx"),
        ("logic [2:0]     stage3_idx [3:0];", "logic [3:0][2:0] stage3_idx;", "search_ms1.stage3_idx"),
        ("logic [3:0]     stage4_idx [1:0];", "logic [1:0][3:0] stage4_idx;", "search_ms1.stage4_idx"),
        ("    return  tmp;\nend\nendfunction : scr1_lead_zeros_cnt_2",
         "    scr1_lead_zeros_cnt_2 = tmp;\nend\nendfunction", "search_ms1.return2"),
        ("    return res;\nend\nendfunction : scr1_lead_zeros_cnt_32",
         "    scr1_lead_zeros_cnt_32 = res;\nend\nendfunction", "search_ms1.return32"),
    ]
    for old, new, label in reps:
        s = replace_once(s, old, new, label)
    open(dst, "w").write(s)

def main():
    kind, src, dst = sys.argv[1], sys.argv[2], sys.argv[3]
    fn = {"bht": lambda a,b: shutil.copyfile(a,b), "btb": prep_btb, "ibtb": prep_ibtb,
          "ras": prep_ras, "ras_inc": prep_ras_inc, "ifu": prep_ifu,
          "ifu_inc": prep_ifu_inc, "search_ms1": prep_search_ms1}.get(kind)
    if fn is None:
        raise SystemExit(f"unknown kind {kind}")
    fn(src, dst)

if __name__ == "__main__":
    main()
