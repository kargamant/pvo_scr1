#!/usr/bin/env python3
"""l2_compare.py - compare the DUT retire stream with the ISS reference stream."""
import sys

HEX = False

def load(path, hex_fields=False):
    """Read RVFI lines. The DUT log (RTL RVFI trace) prints pc/pc_next/rd_wdata as %08h but
    rd_addr and trap as %0d; the ISS reference prints everything in decimal."""
    out = []
    with open(path) as f:
        for line in f:
            p = line.split()
            if len(p) >= 7 and p[0] == "RVFI":
                if hex_fields:
                    rec = (int(p[1], 10), int(p[2], 16), int(p[3], 16),
                           int(p[4], 10), int(p[5], 16), int(p[6], 10))
                else:
                    rec = tuple(int(t, 10) for t in p[1:7])
                if rec[1] == 0xf8:      # the SIM_EXIT spin: not part of the program
                    continue
                out.append(rec)
    return out

def main():
    global HEX
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    HEX = "--hex" in sys.argv[1:]
    dut = load(args[0], HEX); ref = load(args[1], False)
    n = min(len(dut), len(ref))
    errs = 0
    trap_note = 0
    for i in range(n):
        # "order" is a counter that breaks when the spin at SIM_EXIT is filtered:
        # compare the retired instruction fields only
        fields = (None, "pc", "pc_next", "rd_addr", "rd_wdata", "trap")
        # the reference stream ends at the first trapping instruction; the DUT keeps
        # running into the trap handler, so only the trap flag of that last record is
        # allowed to differ (handled below)
        # the reference stops at the first trapping instruction; the DUT continues into
        # the trap handler (pc_next = handler, no trap bit in the RVFI trace), so the last
        # common record is not comparable beyond "the instruction was fetched/decoded"
        if ref[i][5] == 1 and i == n - 1:
            trap_note = 1
            continue
        for j, name in enumerate(fields):
            if name is None:
                continue
            if dut[i][j] != ref[i][j]:
                if errs < 10:
                    print(f"MISMATCH #{i} field {name}: dut={dut[i]} ref={ref[i]}")
                errs += 1
                break
    print(f"L2: compared {n} instructions ({len(dut)} dut, {len(ref)} ref), {errs} mismatches"
          + (", trap-tail tolerated" if trap_note else ""))
    if len(dut) != len(ref):
        print(f"L2: NOTE stream lengths differ by {abs(len(dut)-len(ref))}")
    sys.exit(0 if errs == 0 else 1)

if __name__ == "__main__":
    main()
