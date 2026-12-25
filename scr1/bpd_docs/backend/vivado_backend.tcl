# vivado_backend.tcl - minimal, reproducible Vivado 2023.2 synthesis +
# implementation + timing/power/area project-mode flow for the SCR1 core cluster.
#
# Target: scr1_top_axi (the cluster instance inside the Nexys4DDR project),
#         part xc7a100tcsg324-1 (Nexys4DDR), 30 MHz CPU clock (see core_clk.xdc).
# This is a core-cluster-only flow, NOT a full board build: the Nexys4DDR
# block design (MIG DDR2, AXI interconnect, UART, MMCM) and board pins are not
# included (the Vivado install has no Digilent board files), and no I/O delays
# are applied to the cluster's AXI/JTAG ports.  See README.md.
#
# Environment (set by run_vivado.sh):
#   RTL_DIR     - directory containing core.files, axi_top.files, includes/, ...
#   FPGA_INC    - directory containing scr1_arch_custom.svh
#   OUT_DIR     - output directory (project, reports, console log)
#   TOP         - top module (default scr1_top_axi)
#   PART        - FPGA part (default xc7a100tcsg324-1)
#   JOBS        - parallel jobs (default 8)
#   XDC         - constraint file (default core_clk.xdc next to this script)
#   RUN_IMPL    - 1: run opt/place/phys_opt/route too (default 1)
#
# Usage: vivado -mode batch -nojournal -log <log> -source vivado_backend.tcl

set script_dir [file dirname [file normalize [info script]]]
set rtl_dir    $::env(RTL_DIR)
set fpga_inc   $::env(FPGA_INC)
set out_dir    $::env(OUT_DIR)
set top        $::env(TOP)
set part       $::env(PART)
set jobs       [expr {[info exists ::env(JOBS)] ? $::env(JOBS) : 8}]
set xdc        [expr {[info exists ::env(XDC)] ? $::env(XDC) : "$script_dir/core_clk.xdc"}]
set run_impl   [expr {[info exists ::env(RUN_IMPL)] ? $::env(RUN_IMPL) : 1}]

file mkdir $out_dir
set rep_dir "$out_dir/reports"
file mkdir $rep_dir
set proj_dir "$out_dir/project"
set reuse [expr {[info exists ::env(REUSE_PROJECT)] ? $::env(REUSE_PROJECT) : 0}]

# ---- Source list: core.files + axi_top.files (relative to RTL_DIR) ----------
set rtl_files {}
foreach list_file {core.files axi_top.files} {
    set fh [open "$rtl_dir/$list_file" r]
    while {[gets $fh line] >= 0} {
        set line [string trim $line]
        if {$line eq "" || [string match "#*" $line] || [string match "//*" $line]} {
            continue
        }
        lappend rtl_files "$rtl_dir/$line"
    }
    close $fh
}
puts "INFO: backend: [llength $rtl_files] RTL files from $rtl_dir"
puts "INFO: backend: top=$top part=$part jobs=$jobs"
puts "INFO: backend: xdc=$xdc"

# ---- Create/open project, add RTL + constraints -----------------------------
# REUSE_PROJECT=1 resumes a project whose synth_1 already completed (used to
# emit reports/implementation after a report-stage failure).  Default 0 builds
# a fresh project from scratch.
if {$reuse == 1 && [file exists "$proj_dir/backend.xpr"]} {
    puts "INFO: backend: REUSE_PROJECT=1, opening $proj_dir/backend.xpr"
    open_project "$proj_dir/backend.xpr"
} else {
    file delete -force $proj_dir
    create_project -force backend $proj_dir -part $part
    set_property target_language Verilog [current_project]
    add_files -norecurse -fileset [get_filesets sources_1] $rtl_files
    set_property include_dirs [list "$rtl_dir/includes" $fpga_inc] [get_filesets sources_1]
    set_property verilog_define {SCR1_ARCH_CUSTOM=1} [get_filesets sources_1]
    set_property top $top [get_filesets sources_1]
    add_files -norecurse -fileset [get_filesets constrs_1] $xdc
    set_property target_constrs_file $xdc [get_filesets constrs_1]
    update_compile_order -fileset sources_1


    # Match the Nexys4DDR project strategies (nexys4ddr_scr1.tcl): synthesis
    # Flow_PerfOptimized_high, implementation Performance_ExtraTimingOpt.  If a
    # strategy name is unavailable in this Vivado version, fall back to defaults.
    if {[catch {set_property strategy Flow_PerfOptimized_high [get_runs synth_1]} err]} {
        puts "WARN: backend: synth strategy fallback to default ($err)"
    }
    if {[catch {set_property strategy Performance_ExtraTimingOpt [get_runs impl_1]} err]} {
        puts "WARN: backend: impl strategy fallback to default ($err)"
    }

    # Core-cluster-only flow: the cluster's AXI/JTAG ports are internal nets of
    # the board top (the Nexys4DDR BD), not package pins (the cluster has 543
    # I/O ports vs 210 user I/O on xc7a100t-csg324, so place_design fails with
    # IOBs inserted).  Synthesize out-of-context: no IBUF/OBUF insertion.
    set_property -dict [list "STEPS.SYNTH_DESIGN.ARGS.MORE OPTIONS" "-mode out_of_context"] [get_runs synth_1]
}

proc reports_for_run {tag rep_dir} {
    report_utilization -file "$rep_dir/utilization_${tag}.rpt"
    report_utilization -hierarchical -file "$rep_dir/utilization_${tag}_hier.rpt"
    report_timing_summary -delay_type min_max -report_unconstrained -max_paths 20 \
        -file "$rep_dir/timing_${tag}_summary.rpt"
    report_timing -delay_type max -max_paths 20 -nworst 1 -input_pins -nets \
        -file "$rep_dir/timing_${tag}_setup_paths.rpt"
    report_timing -delay_type min -max_paths 10 -nworst 1 \
        -file "$rep_dir/timing_${tag}_hold_paths.rpt"
    report_power -file "$rep_dir/power_${tag}.rpt"
    check_timing -verbose -file "$rep_dir/check_timing_${tag}.rpt"
    if {[catch {report_clock_utilization -file "$rep_dir/clock_utilization_${tag}.rpt"} err]} {
        puts "WARN: backend: report_clock_utilization skipped ($err)"
    }
}

# ---- Synthesis --------------------------------------------------------------
if {[get_property PROGRESS [get_runs synth_1]] != "100%"} {
    launch_runs synth_1 -jobs $jobs
    wait_on_run synth_1
}
set synth_status [get_property STATUS [get_runs synth_1]]
puts "INFO: backend: synth_1 status=$synth_status"
if {[get_property PROGRESS [get_runs synth_1]] != "100%"} {
    error "backend: synth_1 failed: $synth_status"
}
open_run synth_1
reports_for_run synth $rep_dir

if {!$run_impl} {
    puts "INFO: backend: RUN_IMPL=0, stopping after synthesis"
    exit
}

# ---- Implementation (post-route is the reported timing/power baseline) ------
if {[get_property PROGRESS [get_runs impl_1]] != "100%"} {
    launch_runs impl_1 -to_step route_design -jobs $jobs
    wait_on_run impl_1
}
set impl_status [get_property STATUS [get_runs impl_1]]
puts "INFO: backend: impl_1 status=$impl_status"
if {[get_property PROGRESS [get_runs impl_1]] != "100%"} {
    error "backend: impl_1 failed: $impl_status"
}
open_run impl_1
reports_for_run route $rep_dir
if {[catch {report_design_analysis -timing -logic_level_distribution \
        -file "$rep_dir/design_analysis_route.rpt"} err]} {
    puts "WARN: backend: report_design_analysis skipped ($err)"
}

puts "INFO: backend: done"
