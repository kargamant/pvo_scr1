#!/usr/bin/env python3
"""l2_compare.py - strict comparison of the DUT retire stream with the ISS reference.

Rules (plan §3.5, BPU-F-019/024):
  * every field of every retired instruction (pc, pc_next, rd_addr, rd_wdata, trap)
    must match the independent ISS, including the trap flag;
  * a non-trapping program must match exactly and must reach SIM_EXIT;
  * default (envelope) mode: the reference stops at the first trapping instruction: that
    record must match the DUT trap record (including trap=1), and the DUT must then take
    the trap tail through the reset trap vector (0x1C0) to SIM_EXIT without another
    trap. The handler's own cause/EPC checks are part of the directed trap test / TB PASS.
  * --full-traps: the ISS continues through trap handlers/MRET, so every record of both
    streams (including all trap entries and handler instructions) is compared field by
    field, the lengths must be equal, and both streams must end at SIM_EXIT.
A length mismatch is an error (no min() prefix comparison).
"""
import sys

SIM_EXIT    = 0xF4   # nop at SIM_EXIT; pc_next becomes SIM_STOP and the TB stops
SIM_STOP    = 0xF8   # self-loop at SIM_STOP: not part of the reference stream
TRAP_VECTOR = 0x1C0  # SCR1 reset mtvec base (ADDR_TRAP_DEFAULT in the baseline TB)

HEX = False
FULL_TRAPS = False

def load(path, hex_fields=False):
    """Read RVFI lines. The DUT log prints pc/pc_next/rd_wdata as %08h/hex; the ISS
    reference prints everything in decimal. Trailing SIM_STOP self-loop records emitted
    by the DUT before the TB stops are removed (the ISS never executes them)."""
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
                out.append(rec)
    while out and out[-1][1] == SIM_STOP:
        out.pop()
    return out

def main():
    global HEX, FULL_TRAPS
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    HEX = "--hex" in sys.argv[1:]
    FULL_TRAPS = "--full-traps" in sys.argv[1:]
    if len(args) < 2:
        print("usage: l2_compare.py [--hex] [--full-traps] <dut.log> <ref.log>")
        sys.exit(2)
    try:
        dut = load(args[0], HEX)
        ref = load(args[1], False)
    except OSError as e:
        print(f"L2 FAIL: cannot read stream: {e}")
        sys.exit(1)
    errs = 0
    notes = []

    if not ref:
        print("L2 FAIL: empty reference stream")
        sys.exit(1)
    if not dut:
        print("L2 FAIL: empty DUT stream")
        sys.exit(1)

    trap_idx = next((i for i, r in enumerate(ref) if r[5] == 1), None)
    trap_record_ok = True
    if not FULL_TRAPS and trap_idx is not None and trap_idx != len(ref) - 1:
        print(f"L2 FAIL: reference has trap at #{trap_idx}, not as its last record (#{len(ref)-1})")
        errs += 1

    fields = (None, "pc", "pc_next", "rd_addr", "rd_wdata", "trap")

    if FULL_TRAPS:
        # Full stream mode: traps/handlers/MRET are part of both streams; compare every
        # record, require exact length, and require both streams to finish at SIM_EXIT.
        if len(dut) != len(ref):
            print(f"L2 FAIL: stream length mismatch: dut={len(dut)} ref={len(ref)} "
                  f"(full-trap stream must match exactly)")
            errs += 1
        for i in range(min(len(dut), len(ref))):
            for j, name in enumerate(fields):
                if name is None:
                    continue
                if dut[i][j] != ref[i][j]:
                    if errs < 10:
                        print(f"MISMATCH #{i} field {name}: dut={dut[i]} ref={ref[i]}")
                    errs += 1
                    break
        for name, stream in (("dut", dut), ("ref", ref)):
            if not stream or stream[-1][1] != SIM_EXIT or stream[-1][2] != SIM_STOP:
                print(f"L2 FAIL: {name} stream does not reach SIM_EXIT "
                      f"(last={stream[-1] if stream else None})")
                errs += 1
        n_traps = sum(1 for r in ref if r[5] == 1)
        print(f"L2: full-trap compare: {len(ref)} instructions ({len(dut)} dut, {len(ref)} ref "
              f"after SIM_STOP filter), {n_traps} trap record(s), {errs} mismatches")
        sys.exit(0 if errs == 0 else 1)

    if trap_idx is None:
        if len(dut) != len(ref):
            print(f"L2 FAIL: stream length mismatch: dut={len(dut)} ref={len(ref)} "
                  f"(non-trapping program must match exactly)")
            errs += 1
        compare_n = min(len(dut), len(ref))
    else:
        if len(dut) < len(ref):
            print(f"L2 FAIL: DUT stream shorter than reference: dut={len(dut)} ref={len(ref)}; "
                  f"trapping record at #{trap_idx} is missing")
            errs += 1
        compare_n = min(len(dut), len(ref))

    for i in range(compare_n):
        for j, name in enumerate(fields):
            if name is None:
                continue
            if dut[i][j] != ref[i][j]:
                if errs < 10:
                    print(f"MISMATCH #{i} field {name}: dut={dut[i]} ref={ref[i]}")
                errs += 1
                if i == trap_idx:
                    trap_record_ok = False
                break

    if trap_idx is not None and not trap_record_ok:
        notes.append(f"trap record at #{trap_idx} did NOT match; trap tail not evaluated")
    elif trap_idx is not None and len(dut) >= len(ref):
        tail = dut[len(ref):]
        if not tail:
            print("L2 FAIL: trapping record matched but DUT trap tail is empty "
                  "(no handler execution observed)")
            errs += 1
        else:
            if tail[0][1] != TRAP_VECTOR:
                print(f"L2 FAIL: trap tail starts at pc=0x{tail[0][1]:08x}, "
                      f"expected reset trap vector 0x{TRAP_VECTOR:08x}")
                errs += 1
            trap_in_tail = [i for i, r in enumerate(tail) if r[5] == 1]
            if trap_in_tail:
                print(f"L2 FAIL: trap tail contains {len(trap_in_tail)} further trap record(s)")
                errs += 1
            if tail[-1][1] != SIM_EXIT or tail[-1][2] != SIM_STOP:
                print(f"L2 FAIL: trap tail does not reach SIM_EXIT: last pc=0x{tail[-1][1]:08x} "
                      f"pc_next=0x{tail[-1][2]:08x}")
                errs += 1
            notes.append(f"trap record matched at #{trap_idx} (pc=0x{ref[trap_idx][1]:08x}), "
                         f"trap tail {len(tail)} records from 0x{TRAP_VECTOR:08x} to SIM_EXIT")
    else:
        # non-trapping: both streams must end at the SIM_EXIT nop
        for name, stream in (("dut", dut), ("ref", ref)):
            if not stream or stream[-1][1] != SIM_EXIT or stream[-1][2] != SIM_STOP:
                print(f"L2 FAIL: {name} stream does not reach SIM_EXIT (last={stream[-1] if stream else None})")
                errs += 1

    n_cmp = len(ref)
    print(f"L2: compared {n_cmp} instructions ({len(dut)} dut, {len(ref)} ref after SIM_STOP filter), "
          f"{errs} mismatches")
    for n in notes:
        print(f"L2: {n}")
    sys.exit(0 if errs == 0 else 1)

if __name__ == "__main__":
    main()
