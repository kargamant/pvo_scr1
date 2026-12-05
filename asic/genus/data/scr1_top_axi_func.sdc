# Functional block-level budgets in ns for the first logical synthesis run.
set core_period 33.333
set jtag_period 100.0
set rtc_period 30517.578
set core_io_max [expr {0.20 * $core_period}]
set jtag_io_max [expr {0.20 * $jtag_period}]

create_clock -name clk     -period $core_period [get_ports clk]
create_clock -name tck     -period $jtag_period [get_ports tck]
create_clock -name rtc_clk -period $rtc_period  [get_ports rtc_clk]
set_clock_groups -asynchronous -group [get_clocks clk] -group [get_clocks tck] -group [get_clocks rtc_clk]
set_case_analysis 0 [get_ports test_mode]
set_case_analysis 1 [get_ports test_rst_n]

# AXI request and response channels are synchronous to clk.
# ext_irq is intentionally not listed here: with SCR1_IPIC_EN (RV32IMC_MAX) the
# port has no load inside scr1_top_axi, so it must not inherit a clk budget.
set other_inputs [get_ports {clk rtc_clk tck tms tdi trst_n pwrup_rst_n rst_n cpu_rst_n test_mode test_rst_n fuse_mhartid* fuse_idcode* irq_lines* soft_irq}]
# Asynchronous inputs, false-pathed on purpose:
#  - irq_lines: sampled by the IPIC two-FF synchroniser (SCR1_IPIC_SYNC_EN).
# ext_irq is deliberately absent: with SCR1_IPIC_EN the port has no load and
# Genus removes it at elaboration, so the constraint cannot reference it.
set async_inputs [get_ports {irq_lines*}]
set axi_inputs  [remove_from_collection [remove_from_collection [all_inputs] $other_inputs] $async_inputs]
set axi_outputs [remove_from_collection [all_outputs] [get_ports {tdo tdo_en sys_rst_n_o sys_rdc_qlfy_o}]]
set_input_delay  -clock clk -max $core_io_max $axi_inputs
set_input_delay  -clock clk -min 0.0          $axi_inputs
set_output_delay -clock clk -max $core_io_max $axi_outputs
set_output_delay -clock clk -min 0.0          $axi_outputs

set_input_delay  -clock clk -max $core_io_max [get_ports soft_irq]
set_input_delay  -clock clk -min 0.0          [get_ports soft_irq]
set_output_delay -clock clk -max $core_io_max [get_ports {sys_rst_n_o sys_rdc_qlfy_o}]
set_output_delay -clock clk -min 0.0          [get_ports {sys_rst_n_o sys_rdc_qlfy_o}]

# External JTAG master changes TMS/TDI on falling TCK and samples TDO on rising TCK.
set_input_delay  -clock tck -clock_fall -max $jtag_io_max [get_ports {tms tdi}]
set_input_delay  -clock tck -clock_fall -min 0.0          [get_ports {tms tdi}]
set_output_delay -clock tck -max $jtag_io_max [get_ports {tdo tdo_en}]
set_output_delay -clock tck -min 0.0          [get_ports {tdo tdo_en}]

# Asynchronous IRQ inputs are not timed against clk: they reach the IPIC
# synchroniser as data and the SoC owns their integrity.
set_false_path -from $async_inputs

# POR, functional resets, JTAG reset and static fuse buses still have no SoC
# I/O timing contract. They stay visible for review in check_timing_intent.
