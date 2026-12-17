#!/usr/bin/env python3
"""mem_compare.py - compare the final DUT memory image with the ISS memory image.

Both files are one 32-bit little-endian word per line in hex (full 1 MiB).
Exact word equality is required; prints the first mismatching addresses and a count.
"""
import sys

def load(path):
    with open(path) as f:
        return [int(line.strip(), 16) for line in f if line.strip()]

def main():
    if len(sys.argv) != 3:
        print("usage: mem_compare.py <dut.mem> <ref.mem>")
        return 2
    dut = load(sys.argv[1]); ref = load(sys.argv[2])
    if len(dut) != len(ref):
        print(f"MEM FAIL: image length mismatch: dut={len(dut)} words ref={len(ref)} words")
        return 1
    errs = 0
    for i, (d, r) in enumerate(zip(dut, ref)):
        if d != r:
            if errs < 10:
                print(f"MEM MISMATCH word {i} addr=0x{4*i:08x}: dut={d:08x} ref={r:08x}")
            errs += 1
    if errs:
        print(f"MEM FAIL: {errs} mismatching words of {len(ref)}")
        return 1
    print(f"MEM PASS: {len(ref)} words ({len(ref)*4} bytes) identical")
    return 0

if __name__ == "__main__":
    sys.exit(main())
