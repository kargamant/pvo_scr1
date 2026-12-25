# Core-cluster-only timing constraints for the SCR1 backend batch flow.
#
# Frequency source: fpga/nexys4ddr/scr1/src/scr1_arch_custom.svh sets
#   SCR1_PTFM_CORE_CLK_FREQ = 30000000
# and fpga/nexys4ddr/scr1/constrs/nexys4ddr_scr1_synth.xdc defines
#   CPU_CLK_VIRT = 33.333 ns (30 MHz), generated on the board by clk_wiz_0
#   from CLK100MHZ (10 ns).  The board project also constrains JTAG_TCK and
#   board-level I/O; those do not exist in the core-cluster-only flow.
#
# This flow synthesizes `scr1_top_axi` directly (the same cluster instance
# `i_scr1` that the Nexys4DDR board top instantiates), so only the CPU clock
# is created.  The board BD (MIG DDR2, AXI interconnect, UART, clk_wiz) and
# board I/O are NOT part of this measurement; see README.md.
create_clock -name CPU_CLK -period 33.333 -waveform {0.000 16.666} [get_ports clk]

# JTAG debug clock: the board timing XDC constrains JTAG_TCK at 100 ns and
# declares it asynchronous to the CPU clock.  The cluster's JTAG ports are
# internal nets in the board build; here the same clock/false-path relationship
# is applied to the `tck` port so the TAPC/DM domain is not left unconstrained.
# (Board I/O delays on JC[*] / FTDI are not applied in this core-cluster flow;
#  rtc_clk is tied to 0 in the board top, so it gets no clock here either.)
create_clock -period 100.000 -name JTAG_TCK -waveform {0.000 50.000} [get_ports tck]
set_clock_groups -asynchronous -group {CPU_CLK} -group {JTAG_TCK}
