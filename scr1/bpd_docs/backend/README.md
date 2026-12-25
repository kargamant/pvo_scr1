# Backend measurement flow (synthesis / timing / area / power)

Measured on the fixed-RTL baseline (`04e6324`, RTL == `bpd@7781aa6`), with the
Nexys4DDR FPGA configuration (`SCR1_ARCH_CUSTOM=1`, `SCR1_CFG_RV32IMC_MAX`,
RV32IMC + BPU all-on: BHT=1024, BTB=256, RAS=4, IBTB=64, RVIUN, RVCLO,
IFU queue=4).  Results and limitations are reported in
[`../proposals/BACKEND.md`](../proposals/BACKEND.md).

No ASIC PDK / OpenROAD / OpenSTA / ASIC power tooling is installed on this
machine, so **all numbers are FPGA (Xilinx 7-series / Nexys4DDR) estimates, not
ASIC sign-off**.  Vivado power is vectorless (no SAIF), i.e. an estimate, not a
measured activity-based number.

## Target

* Board/project: Digilent Nexys4DDR, part `xc7a100tcsg324-1`; top of the
  board build is `nexys4ddr_scr1` (FPGA project: `fpga/nexys4ddr/scr1/`).
* The board project wraps the SCR1 cluster (`scr1_top_axi`, instance `i_scr1`)
  in a block design with MIG DDR2, AXI SmartConnect, UART, GPIO and `clk_wiz_0`
  (CPU clock 30 MHz, DDR 200 MHz).  The Vivado 2023.2 installation here has no
  Digilent board files (`get_board_parts *nexys*` is empty), so the original
  `nexys4ddr_scr1.tcl` cannot create the board project as-is.
* This flow therefore synthesizes and implements **`scr1_top_axi` directly**
  (the same cluster instance, full core + debug/SCU/IPIC/TDU + TCM + timer +
  AXI bridges) on the same part, with the project's CPU clock: 30 MHz
  (`33.333 ns`, `SCR1_PTFM_CORE_CLK_FREQ = 30000000`, mirroring `CPU_CLK_VIRT`
  in `fpga/nexys4ddr/scr1/constrs/nexys4ddr_scr1_synth.xdc`; see
  `core_clk.xdc`).  It is **core-cluster-only, not a board build**: the BD
  (DDR2 MIG, interconnect, UART), board pins and board I/O delays are not
  included.
* The cluster exposes 543 I/O ports while xc7a100t-csg324 has 210 user I/O, so
  implementing it as a pin-level top fails IO placement (`[Place 30-415]`);
  the flow therefore synthesizes with `-mode out_of_context` (no IBUF/OBUF
  insertion).  `core_clk.xdc` also mirrors the board's JTAG_TCK (100 ns period, 10 MHz)
  constraint and its asynchronous relationship to `CPU_CLK`; `rtc_clk` is
  tied to 0 in the board top and gets no clock here.  AXI/JTAG data ports have
  no input/output delays (internal register-to-register timing only).
  Synthesis strategy `Flow_PerfOptimized_high` and implementation strategy
  `Performance_ExtraTimingOpt` mirror `nexys4ddr_scr1.tcl` (with fallback to
  defaults if a name is missing).

## Files

| File | Purpose |
|---|---|
| `core_clk.xdc` | 30 MHz `CPU_CLK` constraint on the `clk` port (frequency source documented in the file) |
| `vivado_backend.tcl` | Vivado 2023.2 project-mode batch flow: synth → opt/place/phys_opt/route, writes utilization/timing/power/QoR/check_timing reports |
| `run_vivado.sh` | Wrapper: `run_vivado.sh fixed|prefix [out_dir]`; logs to `/tmp/backend_vivado_<label>.log` |
| `yosys_prep.py` | Builds a temporary Yosys-0.71-compatible RTL copy (see below); never modifies repository RTL |
| `run_yosys.sh` | Yosys 0.71 cross-check: `run_yosys.sh fixed|prefix [out_dir]`; steps `parse generic xilinx` |

Outputs go to `scr1/build/backend/` (ignored by git; not part of the patch).
Logs are copied to `/tmp/backend_*`.

## Commands

```bash
cd /home/toast/pvo_backend
# Vivado 2023.2 (settings sourced by the script)
JOBS=8 scr1/bpd_docs/backend/run_vivado.sh fixed
JOBS=8 scr1/bpd_docs/backend/run_vivado.sh prefix   # pre-fix RTL 8b25359, see below
# resume after a report-stage failure without re-synthesizing:
REUSE_PROJECT=1 JOBS=8 scr1/bpd_docs/backend/run_vivado.sh fixed

# Yosys 0.71 (yowasp build at ~/.local/bin/yosys): parse/proc/opt/stat only
STEPS=parse scr1/bpd_docs/backend/run_yosys.sh fixed
STEPS=parse scr1/bpd_docs/backend/run_yosys.sh prefix

# Yosys 0.33 native build (+ yosys-abc) for ABC-mapped cell counts:
# the yowasp 0.71 ABC step exits silently in this environment (see below).
YOSYS=/home/toast/verif-diplom/build/tools-yosys/bin/yosys STEPS="xilinx generic"   scr1/bpd_docs/backend/run_yosys.sh fixed
YOSYS=/home/toast/verif-diplom/build/tools-yosys/bin/yosys STEPS="xilinx generic"   scr1/bpd_docs/backend/run_yosys.sh prefix
```

`prefix` RTL is materialized as `/tmp/backend_prefix/scr1/src` from
`git archive 8b25359 scr1/src`; `run_vivado.sh`/`run_yosys.sh` create it on
demand.  The pre-fix snapshot differs from fixed in 4 files (`scr1_pipe_btb.sv`,
`scr1_pipe_exu.sv`, `scr1_pipe_ifu.sv`, `scr1_pipe_top.sv`, +60/−27 lines:
D-01 early-steer entry-alignment/`btb_steerable` gate; D-02 BTB flush on
`fence.i`).  Everything else (config, constraints, part, top, wrapper) is
identical, so the deltas isolate those fixes.

## Vivado reports

For each run (`synth` and `route`): `utilization*.rpt` (flat + hierarchical),
`timing_*_summary.rpt` (WNS/TNS/WHS/THS, clock, unconstrained), setup/hold
paths, `power_*.rpt` (vectorless), `qor_*.rpt`, `check_timing_*.rpt`,
`clock_utilization_*.rpt`, `design_analysis_route.rpt` (logic levels).

## Yosys compatibility copy (not an RTL change)

Yosys 0.71 cannot read the pinned RTL directly.  `yosys_prep.py` copies
`scr1/src` to `/tmp/backend_yosys_<label>_work` and applies semantics-preserving
rewrites, asserting every expected original text is present:

* `scr1_hdu.svh`: `$clog2(SCR1_CSR_ADDR_HDU_MSPAN)` / `$clog2(8)` → `2` / `3`;
* `scr1_search_ms1.svh`, `scr1_ipic.sv`: search helpers return packed `{vd,idx}`
  vectors instead of unpacked structs; IPIC result signals unpacked→packed;
* `scr1_pipe_ifu.sv`, `scr1_pipe_mprf.sv`: `'{...}` reset patterns → per-element
  reset loops;
* `scr1_scu.sv`: `$bits(<type>)` → known widths (8 and 4);
* `scr1_pipe_mprf.sv`/`scr1_pipe_ifu.sv` as above; `scr1_pipe_ras.sv`: unpacked
  struct array → equal-content packed `{valid,ra}` vector (Yosys otherwise
  infers a false latch);
* `scr1_pipe_ras`/`scr1_ipic`/`scr1_pipe_bpred`: function `return` → function-name
  assignment; named `endfunction/endmodule` labels stripped; bpred's
  `SCR1_OPCODE_BRANCH`/`SCR1_OPCODE_JAL` localparams renamed to avoid a Yosys
  clash with the `$unit` enum; `scr1_dm.svh` parameter arithmetic → literals;
  `scr1_dm.sv` size-less/arithmetic casts simplified; `scr1_mem_axi.sv`
  `bit'(param)` → `param`.

Yosys top is `scr1_core_top` (core + debug/SCU/IPIC/TDU, no TCM/timer/AXI
bridges): the full `scr1_top_axi` uses `req_status[ptr].field` arrays of packed
structs in `scr1_mem_axi.sv`, which Yosys cannot map.  All files are read as one
compilation unit (single `core.sv`) so header include guards apply once and
enum items are not duplicated.

Two Yosys builds are used:
* **Yosys 0.71** (`~/.local/bin/yosys`, yowasp/WASM): `parse` step
  (`read_verilog -sv; hierarchy; proc; opt; stat`) succeeds and gives RTLIL
  coarse-cell counts.  Its ABC step (`synth`/`synth_xilinx`) exits 0 silently
  right after `Running ABC command` on this host, so it produces no mapped
  netlist.  That is a tool/environment limitation, not a design failure.
* **Yosys 0.33** native build found at
  `/home/toast/verif-diplom/build/tools-yosys/bin/yosys` (with `yosys-abc`):
  `synth_xilinx -family xc7` and generic `synth` complete, giving LUT/FF/
  RAM64M/DSP counts and the generic gate-level cell count.  There are no
  BRAMs in the core-only top (TCM is outside `scr1_core_top`); block RAM is
  only in the Vivado full-cluster result.

Yosys is a cross-check and block-level breakdown; Vivado remains the
authoritative area/timing/power source for the cluster.  Mapped LUT counts
differ between the two tools (Yosys does not use LUT6_2 dual outputs /
its distributed-RAM mapping differs); compare totals and relative deltas, not
individual block LUT numbers.

## What is NOT covered

* No ASIC technology/PDK; no OpenROAD/OpenSTA/PrimeTime; no ASIC STA, no ASIC
  area or power.  FPGA timing is not ASIC STA; 7-series LUT/FF/BRAM/DSP counts
  are not standard-cell area.
* No board build (no MIG/DDR2, AXI interconnect, UART, MMCM, pins); no I/O
  timing sign-off; no bitstream/on-board validation.
* Power is Vivado vectorless estimation (default clock/signal toggle activity),
  post-route, not SAIF/VCD activity and not silicon measurement; no IR-drop,
  no board power, no thermal measurement.
* OOC timing: clock insertion delay/skew are estimated from the OOC port
  (`[Timing 38-242] HD.CLK_SRC ... not set` for `clk`/`tck`); the board build's
  MMCM/BUFG clock tree is not modelled, so absolute WNS/WHS may differ from a
  board-level implementation.  `rtc_clk` is unconstrained here (tied to 0 in
  the board top: 1 no_clock / 2 unconstrained internal endpoints).
* No post-synthesis/post-route gate-level simulation with the 62-test suite.
* Yosys generic/Xilinx numbers are for `scr1_core_top`, not the full cluster
  (no TCM/timer/AXI bridges), and come from a different Yosys version/build
  than the requested 0.71 (0.71 ABC is unusable here).
* `scr1_top_axi` with `rtc_clk` tied to 0 (as in the board top); no JTAG
  activity; no TCM/DDR memory content.
