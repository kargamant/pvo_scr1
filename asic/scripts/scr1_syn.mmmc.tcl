# MMMC configuration for SCR1 (script flow, gpdk045, ss 1.08 V / 125 C).
#
# Chosen corner: the only one where SRAM macro libraries exist
# (/local_disk/data/ram/leon/max/*_slow.lib: nom_voltage 1.08, 125 C, slow).
# Standard cells at the same corner: gpdk045_basicCells_ss_1P08V_125C.lib.
#
# Sourced by run_syn_scr1.tcl through `read_mmmc`, so libraries, RC corners,
# the constraint mode (our SDC) and the analysis views are all defined here.
# Do NOT call read_libs / read_sdc / read_qrc in the same session afterwards.

set PDK_PATH "/local_disk/tech/gpdk045"
set CORNER   "ss_1P08V_125C"

if {[file exists ./data/scr1_top_axi_func.sdc]} {
    set mmmc_data ./data
} else {
    set mmmc_data ../data
}
set path_sdc "${mmmc_data}/scr1_top_axi_func.sdc"
puts "MMMC SDC : $path_sdc"
if {![file exists $path_sdc]} { error "SDC not found: $path_sdc" }

#------------------------------------------------------------------------------
# Timing libraries: standard cells + SRAM macros at the same corner
#------------------------------------------------------------------------------
set std_libs [list \
    "${PDK_PATH}/stdcells/FE-Liberty/LIBERTY/gpdk045_basicCells_${CORNER}.lib" \
    "${PDK_PATH}/stdcells/FE-Liberty/LIBERTY/gpdk045_multibitsDFF_${CORNER}.lib" ]

set mem_candidates [list \
    /local_disk/data/ram/leon/max/MEM2_4096X32_slow.lib \
    /local_disk/data/ram/leon/max/MEM1_256X32_slow.lib ]

set mem_libs {}
foreach lib $mem_candidates {
    if {[file exists $lib]} {
        puts "MMMC memory library: $lib"
        lappend mem_libs $lib
    } else {
        puts "MMMC NOTE: memory library absent, skipped: $lib"
    }
}

set all_libs [concat $std_libs $mem_libs]
foreach lib $std_libs {
    if {![file exists $lib]} { error "missing standard cell library: $lib" }
}
puts "MMMC library set: $all_libs"

create_library_set -name ss1p080v125 -timing $all_libs

create_timing_condition -name ss1p080v125 \
  -library_set ss1p080v125

#------------------------------------------------------------------------------
# RC corners
#------------------------------------------------------------------------------
create_rc_corner -name rcw_125 \
  -temperature {125} \
  -qrc_tech "${PDK_PATH}/QRS/rcworst/qrcTechFile"

create_rc_corner -name rcb_125 \
  -temperature {125} \
  -qrc_tech "${PDK_PATH}/QRS/rcbest/qrcTechFile"

create_delay_corner -name ss1p080v125rcw_s \
  -timing_condition ss1p080v125 \
  -rc_corner rcw_125

create_delay_corner -name ss1p080v125rcb_s \
  -timing_condition ss1p080v125 \
  -rc_corner rcb_125

#------------------------------------------------------------------------------
# Constraint mode (functional SDC) and analysis views
#------------------------------------------------------------------------------
create_constraint_mode -name func_ss \
  -sdc_files "${path_sdc}"

create_analysis_view -name func_ss1p080v125rcw_s \
  -constraint_mode func_ss \
  -delay_corner ss1p080v125rcw_s

create_analysis_view -name func_ss1p080v125rcb_s \
  -constraint_mode func_ss \
  -delay_corner ss1p080v125rcb_s

set_analysis_view -setup { func_ss1p080v125rcw_s func_ss1p080v125rcb_s }

puts "MMMC configured: library set ss1p080v125, views func_ss1p080v125rcw_s / rcb_s"
