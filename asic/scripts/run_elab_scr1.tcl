# SCR1 elaboration in Genus (MMMC, script flow). Minimal first pass.
#
# Run from ~/lab_scr1/scr1_syn, where data/ and scr1_syn.mmmc.tcl live.
puts "Hostname : [info hostname]"
set DESIGN scr1_top_axi

if {![file exists ./data/scr1_syn.f]} {
    error "source this script from the directory that contains data/ and scr1_syn.mmmc.tcl"
}
set DATA_PATH  ./data
set PDK_PATH   "/local_disk/tech/gpdk045"

set_db init_hdl_search_path ". ${DATA_PATH}/rtl ${DATA_PATH}/rtl/includes ${DATA_PATH}/config ${DATA_PATH}/rtl_asic"
# Must be set before the design is read (before read_mmmc), otherwise ignored.
set_db / .lp_insert_clock_gating true
set_db / .information_level 7
set_db timing_report_fields {cell arc timing_point delay fanout load transition incr_delay arrival}

# Libraries (std cells + SRAM macros), RC corners, SDC constraint mode and
# analysis views are all defined in the MMMC file. Do not call read_libs here.
read_mmmc ./scr1_syn.mmmc.tcl

# Memory LEFs are required, otherwise Genus marks MEM2_4096X32 'avoid'
# ("no physical data in the LEF file") and will not use it.
read_physical -lef "${PDK_PATH}/PnR/techlef/gsclib045_tech.lef \
                    ${PDK_PATH}/stdcells/FE-Common/LEF/gsclib045_macro.lef \
                    ${PDK_PATH}/stdcells/FE-Common/LEF/gsclib045_multibitsDFF.lef \
                    ${PDK_PATH}/IO/FE-Common/LEF/giolib045.lef \
                    /local_disk/data/ram/leon/lef/MEM2_4096X32.lef \
                    /local_disk/data/ram/leon/lef/MEM1_256X32.lef"

read_hdl -language sv -f ${DATA_PATH}/scr1_syn.f
elaborate $DESIGN
init_design
time_info Elaboration

check_design -unresolved
check_timing_intent
set fh [open ./failed.sdc w]
if {[catch {::dc::sdc_failed_commands} failed_text]} {
    puts $fh "sdc_failed_commands unavailable: $failed_text"
} else {
    puts -nonewline $fh $failed_text
}
close $fh

file mkdir reports_elab
report_area    > reports_elab/area.rpt
report_timing  -max_paths 20 > reports_elab/timing.rpt
report_messages > reports_elab/messages.rpt
report_summary -directory reports_elab

puts "============================"
puts "Elaborated: $DESIGN"
puts "Instances : [llength [get_db insts .name]]"
puts "Registers : [llength [all_registers -edge_triggered]]"
puts "Memories  : [llength [get_db insts -if .is_memory]]"
puts "DONE_ELAB"
