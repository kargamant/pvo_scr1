# SCR1 full synthesis in Genus (MMMC, script flow). Unattended run.
#
# Stages: elaborate -> syn_generic -> syn_map -> syn_opt -> reports -> netlist.
# Every optional report is wrapped in catch so that a missing feature cannot
# abort the run after tens of minutes. Real errors are printed and the run
# continues to the next stage, so the log always ends with a status line.
puts "Hostname : [info hostname]"
set DESIGN  scr1_top_axi
set GEN_EFF medium
set MAP_EFF high

if {![file exists ./data/scr1_syn.f]} { error "run from the directory that contains data/" }
set DATA_PATH ./data
set PDK_PATH  "/local_disk/tech/gpdk045"

set DATE          [clock format [clock seconds] -format "%b%d-%T"]
set _REPORTS_PATH reports_${DATE}
set _OUTPUTS_PATH outputs_${DATE}
set _LOGS_PATH    logs_${DATE}
puts "DATE           : $DATE"
puts "REPORTS        : $_REPORTS_PATH"
puts "OUTPUTS        : $_OUTPUTS_PATH"

set_db init_hdl_search_path ". ${DATA_PATH}/rtl ${DATA_PATH}/rtl/includes ${DATA_PATH}/config ${DATA_PATH}/rtl_asic"
# Must precede the design read (read_mmmc), otherwise Genus ignores it.
set_db / .lp_insert_clock_gating true
set_db / .information_level 7

puts "=== STAGE mmmc ==="
read_mmmc ./scr1_syn.mmmc.tcl

puts "=== STAGE physical ==="
read_physical -lef "${PDK_PATH}/PnR/techlef/gsclib045_tech.lef \
                    ${PDK_PATH}/stdcells/FE-Common/LEF/gsclib045_macro.lef \
                    ${PDK_PATH}/stdcells/FE-Common/LEF/gsclib045_multibitsDFF.lef \
                    ${PDK_PATH}/IO/FE-Common/LEF/giolib045.lef \
                    /local_disk/data/ram/leon/lef/MEM2_4096X32.lef \
                    /local_disk/data/ram/leon/lef/MEM1_256X32.lef"

puts "=== STAGE elaborate ==="
read_hdl -language sv -f ${DATA_PATH}/scr1_syn.f
elaborate $DESIGN
init_design
time_info Elaboration
check_design -unresolved
puts "Instances after elaborate: [llength [get_db insts .name]]"
puts "Memories  after elaborate: [llength [get_db insts -if .is_memory]]"

#------------------------------------------------------------------------------
# Report and output directories
#------------------------------------------------------------------------------
file mkdir ${_REPORTS_PATH} ${_OUTPUTS_PATH} ${_LOGS_PATH}
foreach d {generic map opt final} { file mkdir ${_REPORTS_PATH}/$d }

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
    group_path -name from_macro  -from $macros -to   [all_registers]
    group_path -name to_macro    -to   $macros -from [all_registers]
    group_path -name macro2macro -to   $macros -from $macros
}
set_interactive_constraint_modes ""
puts "Path groups created"

#------------------------------------------------------------------------------
# syn_generic
#------------------------------------------------------------------------------
puts "=== STAGE syn_generic ==="
set_db / .syn_generic_effort $GEN_EFF
if {[catch {syn_generic} err]} { puts "ERROR syn_generic: $err" }
time_info GENERIC
catch {report_area > ${_REPORTS_PATH}/generic/area.rpt}
catch {report_timing -max_paths 20 > ${_REPORTS_PATH}/generic/timing.rpt}
catch {report_messages > ${_REPORTS_PATH}/generic/messages.rpt}
puts "Registers after syn_generic: [llength [all_registers -edge_triggered]]"

#------------------------------------------------------------------------------
# syn_map
#------------------------------------------------------------------------------
puts "=== STAGE syn_map ==="
set_db / .syn_map_effort $MAP_EFF
if {[catch {syn_map} err]} { puts "ERROR syn_map: $err" }
time_info MAPPED
catch {report_area > ${_REPORTS_PATH}/map/area.rpt}
catch {report_timing -max_paths 50 > ${_REPORTS_PATH}/map/timing.rpt}
catch {report_messages > ${_REPORTS_PATH}/map/messages.rpt}
puts "Registers after syn_map: [llength [all_registers -edge_triggered]]"
foreach cg [vfind / -cost_group *] {
    catch {report_timing -group [list $cg] > ${_REPORTS_PATH}/map/[vbasename $cg]_post_map.rpt}
}

#------------------------------------------------------------------------------
# syn_opt
#------------------------------------------------------------------------------
puts "=== STAGE syn_opt ==="
set_db / .syn_opt_effort $MAP_EFF
if {[catch {syn_opt} err]} { puts "ERROR syn_opt: $err" }
time_info OPT
foreach cg [vfind / -cost_group *] {
    catch {report_timing -group [list $cg] > ${_REPORTS_PATH}/opt/[vbasename $cg]_post_opt.rpt}
}

#------------------------------------------------------------------------------
# Final reports and outputs
#------------------------------------------------------------------------------
puts "=== STAGE reports ==="
catch {report_area > ${_REPORTS_PATH}/final/area.rpt}
catch {report_timing -max_paths 100 > ${_REPORTS_PATH}/final/timing.rpt}
catch {report_timing -max_paths 50 -delay_type min > ${_REPORTS_PATH}/final/timing_hold.rpt}
catch {report_power -depth 0 > ${_REPORTS_PATH}/final/power.rpt}
catch {report_clock_gating > ${_REPORTS_PATH}/final/clockgating.rpt}
catch {report_messages > ${_REPORTS_PATH}/final/messages.rpt}
catch {report_summary -directory ${_REPORTS_PATH}/final}
catch {write_snapshot -outdir ${_REPORTS_PATH}/final -tag final}

catch {write_netlist  > ${_OUTPUTS_PATH}/${DESIGN}.v}
# write_sdc can emit an empty file in MMMC mode; fall back to the source SDC.
if {[catch {write_sdc -mode func_ss > ${_OUTPUTS_PATH}/${DESIGN}.sdc}] ||
    [file size ${_OUTPUTS_PATH}/${DESIGN}.sdc] == 0} {
    puts "NOTE: write_sdc produced no constraints, copying the source SDC"
    catch {file copy -force ${DATA_PATH}/scr1_top_axi_func.sdc ${_OUTPUTS_PATH}/${DESIGN}.sdc}
}
catch {write_db ${_OUTPUTS_PATH}/${DESIGN}.db}

puts "============================"
puts "Design     : $DESIGN"
puts "Instances  : [llength [get_db insts .name]]"
puts "NOTE       : register and cell counts are in final_qor.rpt / area.rpt"
puts "AREA_REPORT: [file normalize ${_REPORTS_PATH}/final/area.rpt]"
puts "TIMING     : [file normalize ${_REPORTS_PATH}/final/timing.rpt]"
puts "NETLIST    : [file normalize ${_OUTPUTS_PATH}/${DESIGN}.v]"
puts "SYNTHESIS_FINISHED"
puts "============================"
time_info FINAL
