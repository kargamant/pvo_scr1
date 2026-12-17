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
  ifu   : unpacked queue/steer flag arrays -> packed arrays; assignment
          patterns to '0 (only used by the optional integration harness)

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

def main():
    kind, src, dst = sys.argv[1], sys.argv[2], sys.argv[3]
    fn = {"bht": lambda a,b: shutil.copyfile(a,b), "btb": prep_btb, "ibtb": prep_ibtb,
          "ras": prep_ras, "ifu": prep_ifu}.get(kind)
    if fn is None:
        raise SystemExit(f"unknown kind {kind}")
    fn(src, dst)

if __name__ == "__main__":
    main()
