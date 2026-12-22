# Block-level SDC for scr1_top_axi as an SoC-embedded core.
# The ports are internal SoC interfaces, not package pins:
#   io_axi_*            - AXI to SoC interconnect (synchronous to clk)
#   irq_lines, rtc_clk  - asynchronous SoC inputs (synchronised inside)
#   tck/tms/tdi/tdo/... - SoC JTAG; trst_n async reset
#   pwrup_rst_n/rst_n/cpu_rst_n - SoC resets (assumed synchronous in RTL)
#   sys_rst_n_o/sys_rdc_qlfy_o  - reset/RDC outputs to SoC controller
#   fuse_mhartid/fuse_idcode    - static straps
# 20% I/O budgets, input transition 0.1 ns and 20 fF load are PLACEHOLDERS
# until the SoC interface timing contract is fixed.
# Functional block-level budgets in ns for the first synthesis run.
set core_period 33.333
set jtag_period 100.0
set rtc_period 30517.578
set core_io_max [expr {0.20 * $core_period}]
set jtag_io_max [expr {0.20 * $jtag_period}]

set c_clk [get_ports clk]
set c_tck [get_ports tck]
set c_rtc [get_ports rtc_clk]
create_clock -name clk     -period $core_period $c_clk
create_clock -name tck     -period $jtag_period $c_tck
create_clock -name rtc_clk -period $rtc_period  $c_rtc

set gc_clk [get_clocks clk]
set gc_tck [get_clocks tck]
set gc_rtc [get_clocks rtc_clk]
set cg_args [list set_clock_groups -asynchronous]
lappend cg_args -group $gc_clk
lappend cg_args -group $gc_tck
lappend cg_args -group $gc_rtc
eval $cg_args

set_case_analysis 0 [get_ports test_mode]
set_case_analysis 1 [get_ports test_rst_n]

# Pre-CTS margin: no clock tree / propagated clock at synthesis.
set_clock_uncertainty -setup 0.50 [all_clocks]
set_clock_uncertainty -hold  0.10 [all_clocks]
set_clock_transition 0.10 [all_clocks]

# Placeholder block-level electrical environment (SoC budget TBD).
set clk_ports [get_ports {clk tck rtc_clk}]
set non_clk_inputs [remove_from_collection [all_inputs] $clk_ports]
set_input_transition 0.10 $non_clk_inputs
set_load 0.02 [all_outputs]

# Design rules.
set_max_transition 0.20 [current_design]
set_max_fanout 16 [current_design]

# AXI request/response channels are synchronous to clk.
# ext_irq is absent: with SCR1_IPIC_EN it has no load and Genus drops it.
set other_names {clk rtc_clk tck tms tdi trst_n}
lappend other_names pwrup_rst_n rst_n cpu_rst_n
lappend other_names test_mode test_rst_n
lappend other_names fuse_mhartid* fuse_idcode*
lappend other_names irq_lines* soft_irq
set other_inputs [get_ports $other_names]
# Asynchronous inputs: irq_lines reach the IPIC two-FF synchroniser.
set async_inputs [get_ports {irq_lines*}]
set no_axi [remove_from_collection [all_inputs] $other_inputs]
set axi_inputs [remove_from_collection $no_axi $async_inputs]
set non_axi_out [get_ports {tdo tdo_en sys_rst_n_o sys_rdc_qlfy_o}]
set axi_outputs [remove_from_collection [all_outputs] $non_axi_out]

set_input_delay -clock clk -max $core_io_max $axi_inputs
set_input_delay -clock clk -min 0.0 $axi_inputs
set_output_delay -clock clk -max $core_io_max $axi_outputs
set_output_delay -clock clk -min 0.0 $axi_outputs

set_input_delay -clock clk -max $core_io_max [get_ports soft_irq]
set_input_delay -clock clk -min 0.0 [get_ports soft_irq]
set so_out [get_ports {sys_rst_n_o sys_rdc_qlfy_o}]
set_output_delay -clock clk -max $core_io_max $so_out
set_output_delay -clock clk -min 0.0 $so_out

# JTAG: master changes TMS/TDI on falling TCK, samples TDO on rising.
set jt_in [get_ports {tms tdi}]
set_input_delay -clock tck -clock_fall -max $jtag_io_max $jt_in
set_input_delay -clock tck -clock_fall -min 0.0 $jt_in
set jt_out [get_ports {tdo tdo_en}]
set_output_delay -clock tck -max $jtag_io_max $jt_out
set_output_delay -clock tck -min 0.0 $jt_out

# Asynchronous IRQ inputs (synchronised in IPIC).
set_false_path -from $async_inputs

# Static straps and asynchronous resets.
set static_in [get_ports {fuse_mhartid* fuse_idcode*}]
set reset_in [get_ports {pwrup_rst_n rst_n cpu_rst_n trst_n}]
set_false_path -from $static_in
set_false_path -from $reset_in

# Clock gating checks (ICGs and hand-written scr1_cg).
set cgc_args [list set_clock_gating_check -setup 0.10 -hold 0.05]
lappend cgc_args [current_design]
if {[catch {eval $cgc_args} e]} {
    puts "SDC NOTE: set_clock_gating_check skipped: $e"
}
