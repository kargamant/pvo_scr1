// bp_state_if.sv - end-of-test predictor state observation (grey-box table compare).
// Flattened to fixed maximum sizes; tb_bp_top fills the entries of the configured build.
interface bp_state_if;
    logic [4095:0]        bht_valid;
    logic [4095:0][1:0]   bht_sat;
    logic [255:0]         btb_valid;
    logic [255:0][31:0]   btb_tag;
    logic [255:0][31:0]   btb_target;
    logic [255:0]         btb_safe;
    logic [255:0]         btb_is_cond;
    logic [255:0]         btb_rvclo;
    logic [255:0][31:0]   btb_bht_index;
    logic [63:0]          ibtb_valid;
    logic [63:0][31:0]    ibtb_tag;
    logic [63:0][31:0]    ibtb_target;
    logic [7:0]           ras_valid;
    logic [7:0][31:0]     ras_ra;
endinterface
