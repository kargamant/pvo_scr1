# SCR1 overrides on top of the site takeaway (Base Flow 3.0).
#
# takeaway.setup.gf is the site block.setup.gf copied by prepare_run.sh. It
# sources ../flow/setup/block.setup.template.gf and defines DESIGN_WORK_DIR /
# DESIGN_USER_DATA as paths relative to the Base Flow task directory
# (work_area/genus/tasks/<Task>), not to the directory the Makefile was run in.
# Keep those two variables untouched: rtl.f and the SDC below rely on them.
source ./takeaway.setup.gf

# Top Module Name:
DESIGN_NAME="scr1_top_axi"

# Design work directory / user data come from the site file:
#   DESIGN_WORK_DIR="../../../../work_area"
#   DESIGN_USER_DATA="../../../../data"

DESIGN_RTL_FILES=""
DESIGN_RTL_FILES_LIST="$DESIGN_USER_DATA/rtl.f"
DESIGN_RTL_SEARCH_PATHS=""
DESIGN_FUNC_SDC="$DESIGN_USER_DATA/scr1_top_axi_func.sdc"

GENUS_ELAB_DESIGN_NAME="${DESIGN_NAME}"
GENUS_PHYSICAL_MODE="N"
GENUS_FLOORPLAN_FILE=""
GENUS_USER_MMMC_VIEWS="{func ff 1p100v 0 rcw s}"

# Technology switches inherited from the site file, repeated here so the
# SCR1 configuration is readable on its own:
DESIGN_SWITCH_CONFIG="gpdk045 cells_gpdk045"
DESIGN_SYN_DATA_LOWEST_VT="cells_gpdk045"
DESIGN_IMPL_DATA_LOWEST_VT="cells_gpdk045"
DESIGN_CLOCK_LOWEST_VT="cells_gpdk045"

# First logical run: TCM and cache arrays stay behavioural, no library macro is
# bound, so they are mapped to standard cells (see README: ~543 600 bits).
# Replace this with the site memory .lib list once the SRAM choice is fixed.
DESIGN_MEM_LIST=""
DESIGN_IP_LIST=""
DESIGN_BEIP_LIST=""
