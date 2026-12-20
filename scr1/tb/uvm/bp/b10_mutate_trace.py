#!/usr/bin/env python3
"""B10 negative-control helper: corrupt one expectation in a core BP_TRACE file.

Usage: b10_mutate_trace.py <in_trace> <out_trace> <mode>
Modes:
  output     flip bit 2 of btb_target_o on the first cycle where the BTB hits
  table_bht  flip bit 0 of sat on the first valid BHT entry
  table_btb  flip bit 2 of target on the first valid BTB entry
  table_ibtb flip bit 2 of target on the first valid IBTB entry
  table_ras  flip bit 2 of ra on the first valid RAS entry
The replay test (bp_trace_replay) must FAIL on the mutated file (non-zero mismatches).
"""
import sys

def flip_bin(tok, bit):
    # 32-char binary token, bit 0 = LSB = last character
    i = len(tok) - 1 - bit
    c = tok[i]
    if c == '0':
        n = '1'
    elif c == '1':
        n = '0'
    else:
        raise SystemExit(f"cannot flip non-binary bit {c!r} in {tok!r}")
    return tok[:i] + n + tok[i+1:]

def main():
    if len(sys.argv) != 4:
        raise SystemExit(__doc__)
    src, dst, mode = sys.argv[1:]
    lines = open(src).read().splitlines(True)
    done = False
    out = []
    for line in lines:
        if not done and mode == "output" and line.startswith("C "):
            t = line.split()
            # tokens: C cyc rst inputs(25) outputs(17): btb_hit at 32, btb_target at 33
            if len(t) == 45 and t[32].endswith("1"):
                t[33] = flip_bin(t[33], 2)
                line = " ".join(t) + "\n"
                done = True
        elif not done and line.startswith("T "):
            t = line.split()
            tag = t[1]
            # T <tag> <idx> <valid> <fields...>
            want = {"table_bht": "BHT", "table_btb": "BTB",
                    "table_ibtb": "IBTB", "table_ras": "RAS"}.get(mode)
            if tag == want and len(t) > 4 and t[3].endswith("1"):
                if mode == "table_bht":
                    t[4] = flip_bin(t[4], 0)       # sat[0]
                elif mode == "table_btb":
                    t[5] = flip_bin(t[5], 2)       # target[2]
                elif mode == "table_ibtb":
                    t[4] = flip_bin(t[4], 2)       # target[2]
                elif mode == "table_ras":
                    t[4] = flip_bin(t[4], 2)       # ra[2]
                line = " ".join(t) + "\n"
                done = True
        out.append(line)
    if not done:
        raise SystemExit(f"b10_mutate_trace: no matching record for mode {mode} in {src}")
    open(dst, "w").write("".join(out))
    print(f"b10_mutate_trace: {mode}: wrote {dst}")

if __name__ == "__main__":
    main()
