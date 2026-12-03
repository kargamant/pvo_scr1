# Load the site's standard task and library configuration first.
source ./takeaway.setup.gf

DESIGN_NAME="scr1_top_axi"
DESIGN_WORK_DIR="${PWD}/work_area"
DESIGN_USER_DATA="${PWD}/data"
DESIGN_RTL_FILES=""
DESIGN_RTL_FILES_LIST="${DESIGN_USER_DATA}/rtl.f"
DESIGN_RTL_SEARCH_PATHS=""
DESIGN_FUNC_SDC="${DESIGN_USER_DATA}/scr1_top_axi_func.sdc"

GENUS_ELAB_DESIGN_NAME="${DESIGN_NAME}"
GENUS_PHYSICAL_MODE="N"
GENUS_FLOORPLAN_FILE=""
GENUS_USER_MMMC_VIEWS="{func ff 1p100v 0 rcw s}"
DESIGN_SWITCH_CONFIG="gpdk045 cells_gpdk045"
DESIGN_SYN_DATA_LOWEST_VT="cells_gpdk045"
DESIGN_IMPL_DATA_LOWEST_VT="cells_gpdk045"
DESIGN_CLOCK_LOWEST_VT="cells_gpdk045"

# First pass uses behavioral memories. No library macro is instantiated yet.
DESIGN_MEM_LIST=""
DESIGN_IP_LIST=""
DESIGN_BEIP_LIST=""
GENUS_DATABASE="${DESIGN_WORK_DIR}/${GENUS_SYN_DIR}/out/SynOpt.genus.db"
