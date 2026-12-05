# SCR1 synthesis in Genus - script flow (MMMC variant of the MEPHI lab run_syn.tcl).
#
# Expects to be sourced from the directory that contains ./data and the MMMC
# file (prepare_script_flow.sh assembles both):
#   data/rtl/{includes,core,top}   RTL snapshot
#   data/config/scr1_arch_custom.svh
#   data/scr1_syn.f                file list (+define+/+incdir+)
#   data/scr1_top_axi_func.sdc     constraints (through the MMMC constraint mode)
#   scr1_syn.mmmc.tcl              library set (std cells + SRAM macros), RC
#                                  corners, constraint mode, analysis views
#
# Libraries are defined ONLY in the MMMC file: Genus rejects read_libs once
# read_mmmc has been executed, so do not mix the two styles.
#
# RUN_STAGE:
#   elaborate - read RTL + MMMC, check_design, stop (fast, first pass)
#   generic   - + syn_generic
#   full      - + syn_map / syn_opt / reports / netlist / db

puts "Hostname : [info hostname]"

set DESIGN      scr1_top_axi
set RUN_STAGE   elaborate
set GEN_EFF     medium
set MAP_OPT_EFF high

set PDK_PATH    "/local_disk/tech/gpdk045"

set DATE            [clock format [clock seconds] -format "%b%d-%T"]
set _OUTPUTS_PATH   outputs_${DATE}
set _REPORTS_PATH   reports_${DATE}
set _LOG_PATH       logs_${DATE}

# data/ is next to the script; allow running from one level up as well.
if {[file exists ./data/scr1_syn.f]} {
    set DATA_PATH ./data
} elseif {[file exists ../data/scr1_syn.f]} {
    set DATA_PATH ../data
} else {
    error "data/scr1_syn.f not found: source this script from the directory that contains data/"
}
puts "DATA_PATH : [file normalize $DATA_PATH]"

if {[file exists ./scr1_syn.mmmc.tcl]} {
    set MMMC_FILE ./scr1_syn.mmmc.tcl
} elseif {[file exists ../scr1_syn.mmmc.tcl]} {
    set MMMC_FILE ../scr1_syn.mmmc.tcl
} else {
    error "scr1_syn.mmmc.tcl not found next to the run directory"
}

set_db init_lib_search_path ". ./lib"
set_db init_hdl_search_path ". ${DATA_PATH}/rtl ${DATA_PATH}/rtl/includes ${DATA_PATH}/config ${DATA_PATH}/rtl_asic"
# Must precede the design read (read_mmmc), otherwise Genus ignores it.
set_db / .lp_insert_clock_gating true
set_db / .information_level 7
set_db timing_report_fields {cell arc timing_point delay fanout load transition incr_delay arrival}

#------------------------------------------------------------------------------
# MMMC (libraries incl. SRAM macros, RC corners, SDC constraint mode, views)
#------------------------------------------------------------------------------
puts "Reading MMMC: $MMMC_FILE"
read_mmmc $MMMC_FILE

read_physical -lef "${PDK_PATH}/PnR/techlef/gsclib045_tech.lef \
                    ${PDK_PATH}/stdcells/FE-Common/LEF/gsclib045_macro.lef \
                    ${PDK_PATH}/stdcells/FE-Common/LEF/gsclib045_multibitsDFF.lef \
                    ${PDK_PATH}/IO/FE-Common/LEF/giolib045.lef \
                    /local_disk/data/ram/leon/lef/MEM2_4096X32.lef \
                    /local_disk/data/ram/leon/lef/MEM1_256X32.lef"

#------------------------------------------------------------------------------
# RTL
#------------------------------------------------------------------------------
puts "Reading RTL list: ${DATA_PATH}/scr1_syn.f"
read_hdl -language sv -f ${DATA_PATH}/scr1_syn.f
elaborate $DESIGN
init_design
time_info Elaboration

check_design -unresolved
if {[catch {check_design -all} err]} {
    puts "check_design -all reported: $err"
}

# The SDC is applied through the MMMC constraint mode; do not read_sdc here.
puts "The number of exceptions is [llength [vfind "design:$DESIGN" -exception *]]"
check_timing_intent
set fileId [open ./failed.sdc w]
if {[catch {::dc::sdc_failed_commands} failed_text]} {
    puts $fileId "sdc_failed_commands unavailable: $failed_text"
} else {
    puts -nonewline $fileId $failed_text
}
close $fileId

#------------------------------------------------------------------------------
# Report directories
#------------------------------------------------------------------------------
foreach d [list ${_LOG_PATH} ${_OUTPUTS_PATH} ${_REPORTS_PATH}] {
    if {![file exists $d]} { file mkdir $d; puts "Creating directory $d" }
}
foreach d {generic/timing_path map/timing_path opt_01/timing_path otp_02 final} {
    file mkdir ${_REPORTS_PATH}/$d
}

#------------------------------------------------------------------------------
# Path groups
#------------------------------------------------------------------------------
set_interactive_constraint_modes [all_constraint_modes -active]
reset_path_group -all

set mems   [get_db insts -if .is_memory]
set macros [get_db insts -if .is_macro&&!.is_memory]
set icgs   [filter_collection [all_registers] "is_integrated_clock_gating_cell == true"]
set regs   [remove_from_collection [all_registers -edge_triggered] $icgs]
set allregs [all_registers]
set inp    [all_inputs -no_clocks]
set outp   [all_outputs]

group_path -name in2out -from $inp -to $outp

if {[llength $regs]} {
    group_path -name in2reg  -from $inp     -to $allregs
    group_path -name reg2out -from $allregs -to $outp
    group_path -name reg2reg -from $regs    -to $regs
}
if {[llength $mems]} {
    group_path -name reg2mem -from $regs -to $mems
    group_path -name mem2reg -from $mems -to $regs
}
if {[llength $icgs]} {
    group_path -name reg2clkg -from $allregs -to $icgs
    group_path -name in2clkg  -from $inp     -to $icgs
}
if {[llength $macros]} {
    group_path -name from_macro   -from $macros -to   [all_registers]
    group_path -name to_macro     -to   $macros -from [all_registers]
    group_path -name macro2macro  -to   $macros -from $macros
}

set_interactive_constraint_modes ""

#------------------------------------------------------------------------------
# Elaboration report and early exit
#------------------------------------------------------------------------------
report_area   > ${_REPORTS_PATH}/elaborate_area.rpt
report_timing -max_paths 20 -nworst 5 > ${_REPORTS_PATH}/elaborate_timing.rpt
report_messages > ${_REPORTS_PATH}/elaborate_messages.rpt
report_summary -directory ${_REPORTS_PATH}/

puts "============================"
puts "Elaborated: $DESIGN"
puts "Instances : [llength [get_db insts .name]]"
puts "Registers : [llength [all_registers -edge_triggered]]"
puts "Memories  : [llength [get_db insts -if .is_memory]]"
puts "Macros    : [llength [get_db insts -if .is_macro&&!.is_memory]]"
puts "============================"

if {$RUN_STAGE eq "elaborate"} {
    puts "RUN_STAGE=elaborate: stopping before syn_generic (see ${_REPORTS_PATH}/)"
    return
}

#------------------------------------------------------------------------------
# Synthesis
#------------------------------------------------------------------------------
set_db / .syn_generic_effort $GEN_EFF
syn_generic
time_info GENERIC
report_dp > ${_REPORTS_PATH}/generic/${DESIGN}_datapath.rpt
foreach cg [vfind / -cost_group *] {
    report_timing -group [list $cg] > ${_REPORTS_PATH}/generic/timing_path/${DESIGN}_[vbasename $cg]_gen.rpt
}

if {$RUN_STAGE eq "generic"} {
    puts "RUN_STAGE=generic: stopping after syn_generic"
    return
}

set_db / .syn_map_effort $MAP_OPT_EFF
syn_map
time_info MAPPED
report_dp > ${_REPORTS_PATH}/map/${DESIGN}_datapath.rpt
foreach cg [vfind / -cost_group *] {
    report_timing -group [list $cg] > ${_REPORTS_PATH}/map/timing_path/${DESIGN}_[vbasename $cg]_post_map.rpt
}

set_db / .syn_opt_effort $MAP_OPT_EFF
syn_opt
time_info OPT

foreach cg [vfind / -cost_group *] {
    report_timing -group [list $cg] > ${_REPORTS_PATH}/opt_01/timing_path/${DESIGN}_[vbasename $cg]_post_opt.rpt
}

report_clock_gating > ${_REPORTS_PATH}/final/${DESIGN}_clockgating.rpt
report_power -depth 0 > ${_REPORTS_PATH}/final/${DESIGN}_power.rpt
report_messages > ${_REPORTS_PATH}/final/${DESIGN}_messages.rpt
report_summary -directory ${_REPORTS_PATH}/final/
write_netlist  > ${_OUTPUTS_PATH}/${DESIGN}.v
write_sdc      > ${_OUTPUTS_PATH}/${DESIGN}.sdc
write_db ${_OUTPUTS_PATH}/${DESIGN}.db

puts "============================"
puts "Synthesis Finished ........."
puts "============================"
time_info FINAL
file copy [get_db / .stdout_log] ${_LOG_PATH}/.
