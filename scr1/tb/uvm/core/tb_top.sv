// tb_top.sv - UVM testbench top for the L2 core environment (committed baseline RTL).
// Derived from the SCR1 AHB testbench; replaces the built-in runner with UVM wiring
// and a TB-side retire tap (no RTL changes).

`include "scr1_arch_description.svh"
`include "scr1_ahb.svh"
`ifdef SCR1_IPIC_EN
`include "scr1_ipic.svh"
`endif // SCR1_IPIC_EN

// Full core SVA set (bp_core_assertions, BPU-A-012..036) is only instantiated when
// every predictor structure it asserts about is compiled in (the all-on configs
// CFG-01/09/10/11/12/13/RAS8 and CFG-15-36). Configurations with any structure
// disabled still elaborate and run the core UVM env / CG-09 sweep with the probes
// tied to safe 0 values, but without the core SVA instance.
`ifdef SCR1_BPRED_EN
 `ifdef SCR1_BP_DYNAMIC
  `ifdef SCR1_BP_BTB
   `ifdef SCR1_BP_RAS_EN
    `ifdef SCR1_BP_IBTB
     `ifdef SCR1_BP_RVIUN
      `ifdef SCR1_BP_RVCLO
       `define TB_BP_CORE_SVA_FULL
      `endif // SCR1_BP_RVCLO
     `endif // SCR1_BP_RVIUN
    `endif // SCR1_BP_IBTB
   `endif // SCR1_BP_RAS_EN
  `endif // SCR1_BP_BTB
 `endif // SCR1_BP_DYNAMIC
`endif // SCR1_BPRED_EN

module tb_top;
    import uvm_pkg::*;
    import bp_ref_pkg::*;
    import bpu_uvm_pkg::*;

    `define PIFU i_top.i_core_top.i_pipe_top.i_pipe_ifu
    `define PEXU i_top.i_core_top.i_pipe_top.i_pipe_exu

//-------------------------------------------------------------------------------
// Local parameters
//-------------------------------------------------------------------------------
localparam                          SCR1_MEM_SIZE       = 1024*1024;
localparam                          TIMEOUT             = 'd500_000_000;//20ms;
localparam                          ARCH                = 'h1;
localparam                          COMPLIANCE          = 'h2;
localparam                          ADDR_START          = 'h200;
localparam                          ADDR_TRAP_VECTOR    = 'h240;
localparam                          ADDR_TRAP_DEFAULT   = 'h1C0;

//-------------------------------------------------------------------------------
// Local signal declaration
//-------------------------------------------------------------------------------
logic                                   rst_n;
`ifndef VERILATOR
logic                                   clk         = 1'b0;
`endif // VERILATOR
logic                                   rtc_clk     = 1'b0;
`ifdef SCR1_IPIC_EN
logic [SCR1_IRQ_LINES_NUM-1:0]          irq_lines;
`else // SCR1_IPIC_EN
logic                                   ext_irq;
`endif // SCR1_IPIC_EN
logic                                   soft_irq;
logic [31:0]                            fuse_mhartid;
integer                                 imem_req_ack_stall;
integer                                 dmem_req_ack_stall;

logic                                   test_mode   = 1'b0;
`ifdef SCR1_DBG_EN
logic                                   trst_n;
logic                                   tck;
logic                                   tms;
logic                                   tdi;
logic                                   tdo;
logic                                   tdo_en;
`endif // SCR1_DBG_EN

// Instruction Memory Interface
logic   [3:0]                           imem_hprot;
logic   [2:0]                           imem_hburst;
logic   [2:0]                           imem_hsize;
logic   [1:0]                           imem_htrans;
logic   [SCR1_AHB_WIDTH-1:0]            imem_haddr;
logic                                   imem_hready;
logic   [SCR1_AHB_WIDTH-1:0]            imem_hrdata;
logic                                   imem_hresp;

// Memory Interface
logic   [3:0]                           dmem_hprot;
logic   [2:0]                           dmem_hburst;
logic   [2:0]                           dmem_hsize;
logic   [1:0]                           dmem_htrans;
logic   [SCR1_AHB_WIDTH-1:0]            dmem_haddr;
logic                                   dmem_hwrite;
logic   [SCR1_AHB_WIDTH-1:0]            dmem_hwdata;
logic                                   dmem_hready;
logic   [SCR1_AHB_WIDTH-1:0]            dmem_hrdata;
logic                                   dmem_hresp;

// Wathdogs
int unsigned                            watchdogs_cnt;

int unsigned                            f_results;
int unsigned                            f_info;

string                                  s_results;
string                                  s_info;
`ifdef SIGNATURE_OUT
string                                  s_testname;
bit                                     b_single_run_flag;
`endif  //  SIGNATURE_OUT
`ifdef VERILATOR
logic [255:0]                           test_file;
`else // VERILATOR
string                                  test_file;
`endif // VERILATOR

bit                                     test_running;
int unsigned                            tests_passed;
int unsigned                            tests_total;

bit [1:0]                               rst_cnt;
bit                                     rst_init;
bit                                     preload_mode = 1'b0;
bit                                     prog_done = 1'b0;
// Mid-run reset injection (opt-in via +MID_RESET_AT_CYCLE=<n> [+MID_RESET_LEN=<n>]).
// Default 1'b1: no effect on existing runs. Used by CG-11 (T-C32) coverage runs.
logic                                   mid_rst_n = 1'b1;
int unsigned                            mid_reset_at = 0;
int unsigned                            mid_reset_len = 4;
// Late reset injection (CG-11 T-C32 late, opt-in via +LATE_RESET_AT_END): after the
// program reaches the SIM_EXIT self-loop (PC 0xF8), wait a few cycles, assert reset
// for +MID_RESET_LEN cycles and release; the program re-runs from the reset vector.
// Default 1'b1: no effect on existing runs.
logic                                   late_rst_n = 1'b1;


`ifdef VERILATOR
function int identify_test (logic [255:0] testname);
    bit res;
    logic [79:0] pattern_compliance;
    logic [22:0] pattern_arch;
begin
    pattern_compliance = 80'h636f6d706c69616e6365; // compliance
    pattern_arch       = 'h61726368;             // arch
    res = 0;
    for (int i = 0; i<= 176; i++) begin
        if(testname[i+:80] == pattern_compliance) begin
            return COMPLIANCE;
        end
    end
    for (int i = 0; i<= 233; i++) begin
        if(testname[i+:23] == pattern_arch) begin
            return ARCH;
        end
    end
    `ifdef SIGNATURE_OUT
        return ~res;
    `else
        return res;
    `endif
end
endfunction : identify_test

function logic [255:0] get_filename (logic [255:0] testname);
logic [255:0] res;
int i, j;
begin
    testname[7:0] = 8'h66;
    testname[15:8] = 8'h6C;
    testname[23:16] = 8'h65;

    for (i = 0; i <= 248; i += 8) begin
        if (testname[i+:8] == 0) begin
            break;
        end
    end
    i -= 8;
    for (j = 255; i >= 0;i -= 8) begin
        res[j-:8] = testname[i+:8];
        j -= 8;
    end
    for (; j >= 0;j -= 8) begin
        res[j-:8] = 0;
    end

    return res;
end
endfunction : get_filename

function logic [255:0] get_ref_filename (logic [255:0] testname);
logic [255:0] res;
int i, j;
logic [79:0] pattern_compliance;
logic [22:0] pattern_arch;
begin
    pattern_compliance = 80'h636f6d706c69616e6365; // compliance
    pattern_arch       = 'h61726368;             // arch

    for(int i = 0; i <= 176; i++) begin
        if(testname[i+:80] == pattern_compliance) begin
            testname[(i-8)+:88] = 0;
            break;
        end
    end

    for(int i = 0; i <= 233; i++) begin
        if(testname[i+:23] == pattern_arch) begin
            testname[(i-8)+:31] = 0;
            break;
        end
    end

    for(i = 32; i <= 248; i += 8) begin
        if(testname[i+:8] == 0) break;
    end
    i -= 8;
    for(j = 255; i > 24; i -= 8) begin
        res[j-:8] = testname[i+:8];
        j -= 8;
    end
    for(; j >=0;j -= 8) begin
        res[j-:8] = 0;
    end

    return res;
end
endfunction : get_ref_filename

function logic [2047:0] remove_trailing_whitespaces (logic [2047:0] str);
int i;
begin
    for (i = 0; i <= 2040; i += 8) begin
        if (str[i+:8] != 8'h20) begin
            break;
        end
    end
    str = str >> i;
    return str;
end
endfunction: remove_trailing_whitespaces

`else // VERILATOR
function int identify_test (string testname);
    begin
        if (testname.substr(0, 3) == "arch") begin
            return ARCH;
        end else if (testname.substr(0, 9) == "compliance") begin
            return COMPLIANCE;
        end else begin
            return 0;
        end
    end
endfunction : identify_test

function string get_filename (string testname);
        int length;
        begin
            length = testname.len();
            testname[length-1] = "f";
            testname[length-2] = "l";
            testname[length-3] = "e";

            return testname;
        end
endfunction : get_filename

function string get_ref_filename (string testname);
    begin
        if (identify_test(test_file) == COMPLIANCE) begin
            return testname.substr(11, testname.len() - 5);
        end else if (identify_test(test_file) == ARCH) begin
            return testname.substr(5, testname.len() - 5);
        end
    end
endfunction : get_ref_filename

`endif // VERILATOR

`ifndef VERILATOR
always #5   clk     = ~clk;         // 100 MHz
always #500 rtc_clk = ~rtc_clk;     // 1 MHz
`endif // VERILATOR

// Reset logic. With +PRELOAD the image is in memory before reset release. Without it,
// reset is held low until prog_driver has written the whole image through prog_if and
// pulsed boot (F8: the sequencer load path is real, not masked by an unconditional
// readmemh).
assign rst_n = (&rst_cnt) & (preload_mode | prog_done) & mid_rst_n & late_rst_n;

always_ff @(posedge clk) begin
    if (~&rst_cnt) rst_cnt <= rst_cnt + 1'b1;
    if (prog_vif.boot) prog_done <= 1'b1;
end


`ifdef SCR1_DBG_EN
initial begin
    trst_n  = 1'b0;
    tck     = 1'b0;
    tdi     = 1'b0;
    #900ns trst_n   = 1'b1;
    #500ns tms      = 1'b1;
    #800ns tms      = 1'b0;
    #500ns trst_n   = 1'b0;
    #100ns tms      = 1'b1;
end
`endif // SCR1_DBG_EN



//-------------------------------------------------------------------------------
// Run tests
//-------------------------------------------------------------------------------

// Image preload: +PROG=<hex> fills the memory before reset release.
string preload_file;
initial begin
    imem_req_ack_stall = 32'hFFFFFFFF;
    dmem_req_ack_stall = 32'hFFFFFFFF;
    // Optional wait-state sweep (T-C27): +IMEM_STALL=<hex> / +DMEM_STALL=<hex>
    // override the stall-shift patterns of the AHB memory model. Default off.
    void'($value$plusargs("IMEM_STALL=%h", imem_req_ack_stall));
    void'($value$plusargs("DMEM_STALL=%h", dmem_req_ack_stall));
    fuse_mhartid = 32'h0;
    preload_mode = $test$plusargs("PRELOAD");
    for (int i = 0; i < SCR1_MEM_SIZE; i++) i_memory_tb.memory[i] = 8'h00;
    if (preload_mode) begin
        if ($value$plusargs("PROG=%s", preload_file)) begin
            $readmemh(preload_file, i_memory_tb.memory);
            $display("PRELOAD: %s into the memory model", preload_file);
        end else begin
            $display("PRELOAD: +PRELOAD set but +PROG=<hex> missing");
        end
    end else begin
        $display("PRELOAD: off; loading through prog_if (reset held until boot)");
    end
end
//-------------------------------------------------------------------------------
// Core instance
//-------------------------------------------------------------------------------
scr1_top_ahb i_top (
    // Reset
    .pwrup_rst_n            (rst_n                  ),
    .rst_n                  (rst_n                  ),
    .cpu_rst_n              (rst_n                  ),
`ifdef SCR1_DBG_EN
    .sys_rst_n_o            (                       ),
    .sys_rdc_qlfy_o         (                       ),
`endif // SCR1_DBG_EN

    // Clock
    .clk                    (clk                    ),
    .rtc_clk                (rtc_clk                ),

    // Fuses
    .fuse_mhartid           (fuse_mhartid           ),
`ifdef SCR1_DBG_EN
    .fuse_idcode            (`SCR1_TAP_IDCODE       ),
`endif // SCR1_DBG_EN

    // IRQ
`ifdef SCR1_IPIC_EN
    .irq_lines              (irq_lines              ),
`else // SCR1_IPIC_EN
    .ext_irq                (ext_irq                ),
`endif // SCR1_IPIC_EN
    .soft_irq               (soft_irq               ),

    // DFT
    .test_mode              (1'b0                   ),
    .test_rst_n             (1'b1                   ),

`ifdef SCR1_DBG_EN
    // JTAG
    .trst_n                 (trst_n                 ),
    .tck                    (tck                    ),
    .tms                    (tms                    ),
    .tdi                    (tdi                    ),
    .tdo                    (tdo                    ),
    .tdo_en                 (tdo_en                 ),
`endif // SCR1_DBG_EN

    // Instruction Memory Interface
    .imem_hprot         (imem_hprot     ),
    .imem_hburst        (imem_hburst    ),
    .imem_hsize         (imem_hsize     ),
    .imem_htrans        (imem_htrans    ),
    .imem_hmastlock     (),
    .imem_haddr         (imem_haddr     ),
    .imem_hready        (imem_hready    ),
    .imem_hrdata        (imem_hrdata    ),
    .imem_hresp         (imem_hresp     ),

    // Data Memory Interface
    .dmem_hprot         (dmem_hprot     ),
    .dmem_hburst        (dmem_hburst    ),
    .dmem_hsize         (dmem_hsize     ),
    .dmem_htrans        (dmem_htrans    ),
    .dmem_hmastlock     (),
    .dmem_haddr         (dmem_haddr     ),
    .dmem_hwrite        (dmem_hwrite    ),
    .dmem_hwdata        (dmem_hwdata    ),
    .dmem_hready        (dmem_hready    ),
    .dmem_hrdata        (dmem_hrdata    ),
    .dmem_hresp         (dmem_hresp     )
);

//-------------------------------------------------------------------------------
// Mid-run reset driver (CG-11 / T-C32): opt-in via +MID_RESET_AT_CYCLE=<n>.
// Counts cycles after the first reset release, then asserts the core reset for
// +MID_RESET_LEN cycles (default 4). The program restarts from the reset vector;
// sb_l2 resets the ISS and its comparison window on every reset (already the case).
//-------------------------------------------------------------------------------
initial begin
    void'($value$plusargs("MID_RESET_AT_CYCLE=%d", mid_reset_at));
    void'($value$plusargs("MID_RESET_LEN=%d", mid_reset_len));
    if (mid_reset_at > 0) begin
        int unsigned cyc = 0;
        wait (rst_n === 1'b1);
        while (cyc < mid_reset_at) begin
            @(posedge clk);
            if (rst_n === 1'b1) cyc++;
        end
        mid_rst_n = 1'b0;
        repeat (mid_reset_len) @(posedge clk);
        mid_rst_n = 1'b1;
    end
end

//-------------------------------------------------------------------------------
// Late reset driver (CG-11 / T-C32 `late`): opt-in via +LATE_RESET_AT_END.
// Detects the architectural SIM_EXIT retire (RVFI tap at PC 0xF8, sampled at negedge
// like the coverage monitor), waits +LATE_RESET_DELAY cycles (default 8), then
// asserts the core reset for +MID_RESET_LEN cycles.  The program restarts from the
// reset vector and completes again; the UVM test keeps the objection until then.
//-------------------------------------------------------------------------------
initial begin
    int unsigned late_delay = 8;
    int unsigned late_len = 4;
    if ($test$plusargs("LATE_RESET_AT_END")) begin
        void'($value$plusargs("LATE_RESET_DELAY=%d", late_delay));
        void'($value$plusargs("MID_RESET_LEN=%d", late_len));
        wait (rst_n === 1'b1);
        forever begin
            @(negedge clk);
            if (rip_vif.valid === 1'b1 && rip_vif.pc === 32'h0000_00F8) break;
        end
        repeat (late_delay) @(posedge clk);
        late_rst_n = 1'b0;
        repeat (late_len) @(posedge clk);
        late_rst_n = 1'b1;
    end
end

//-------------------------------------------------------------------------------
// Memory instance
//-------------------------------------------------------------------------------
scr1_memory_tb_ahb #(
    .SCR1_MEM_POWER_SIZE    ($clog2(SCR1_MEM_SIZE))
) i_memory_tb (
    // Control
    .rst_n                  (rst_n),
    .clk                    (clk),
`ifdef SCR1_IPIC_EN
    .irq_lines              (irq_lines),
`else // SCR1_IPIC_EN
    .ext_irq                (ext_irq),
`endif // SCR1_IPIC_EN
    .soft_irq               (soft_irq),
    .imem_req_ack_stall_in  (imem_req_ack_stall),
    .dmem_req_ack_stall_in  (dmem_req_ack_stall),

    // Instruction Memory Interface
    // .imem_hprot             (imem_hprot ),
    // .imem_hburst            (imem_hburst),
    .imem_hsize             (imem_hsize ),
    .imem_htrans            (imem_htrans),
    .imem_haddr             (imem_haddr ),
    .imem_hready            (imem_hready),
    .imem_hrdata            (imem_hrdata),
    .imem_hresp             (imem_hresp ),

    // Data Memory Interface
    // .dmem_hprot             (dmem_hprot ),
    // .dmem_hburst            (dmem_hburst),
    .dmem_hsize             (dmem_hsize ),
    .dmem_htrans            (dmem_htrans),
    .dmem_haddr             (dmem_haddr ),
    .dmem_hwrite            (dmem_hwrite),
    .dmem_hwdata            (dmem_hwdata),
    .dmem_hready            (dmem_hready),
    .dmem_hrdata            (dmem_hrdata),
    .dmem_hresp             (dmem_hresp )
);

//-------------------------------------------------------------------------------
// Phase-0 branch-predictor profiling (tb-only, opt-in via -DSCR1_BP_PROFILE).
// Pure observation of DUT signals: no drive, no effect on core logic/timing.
//-------------------------------------------------------------------------------
`ifdef SCR1_BP_PROFILE
longint unsigned bpp_cycles    = 0;  // clocks after reset deassert
longint unsigned bpp_instret   = 0;  // retired instructions  -> IPC
longint unsigned bpp_branches  = 0;  // retired branches+jumps -> branch density
longint unsigned bpp_mispred   = 0;  // mispredicts            -> MPKI
longint unsigned bpp_fe_bubble = 0;  // frontend starvation: IDU ready but IFU not valid
// Phase-0.b: split the frontend bubble by cause (which lever addresses it)
longint unsigned bpp_bp_redir  = 0;  // predicted-taken redirects (late, at queue output)
longint unsigned bpp_exu_redir = 0;  // EXU redirects (mispredict/trap)
longint unsigned bpp_bub_bp    = 0;  // bubbles in shadow of a bp redirect  -> EARLY BTB addressable
longint unsigned bpp_bub_exu   = 0;  // bubbles in shadow of an EXU redirect -> accuracy addressable
longint unsigned bpp_bub_other = 0;  // bubbles not near any redirect        -> inherent (queue/mem)
int unsigned     bpp_bp_shadow  = 0;
int unsigned     bpp_exu_shadow = 0;
localparam int unsigned BPP_W = 2;   // shadow window (cycles) after a redirect
// Stage B1: early-BTB coverage/correctness, evaluated at each taken redirect
longint unsigned bpp_btb_cover   = 0; // taken redirect where BTB already had an entry
longint unsigned bpp_btb_correct = 0; // ... and the cached target matched the actual target
// Taken-transfer alignment classification (steerability): safe vs the unsafe cases
longint unsigned bpp_taken_total = 0; // all taken jumps/branches retired
longint unsigned bpp_taken_safe  = 0; // ends on a word boundary -> steerable
longint unsigned bpp_taken_rvclo = 0; // RVC in the low half   -> the predecode wall
longint unsigned bpp_taken_rviun = 0; // RVI on an odd halfword (word-straddling) -> also unsafe
// Cost of decoupling BHT from the steer: a steered branch the BHT then calls
// not-taken -> misfetch flush to the sequential path (a bubble the book's
// fetch-time counter gating would avoid).
longint unsigned bpp_steer_misfetch = 0;
// Phase-2 (rvi_unaligned straddle steer): how many straddle steers were armed and
// how many committed (early redirect, no flush). arm >> commit is fine (subset may
// re-arm on stalls); commit=0 means the safe subset never fired in this workload.
longint unsigned bpp_straddle_arm     = 0;
longint unsigned bpp_straddle_commit  = 0;
longint unsigned bpp_rvclo_commit     = 0;  // rvc_low early-steer commits (no-flush + squash)
longint unsigned bpp_ibtb_hit         = 0;  // indirect jumps whose I-BTB target matched actual (no mispredict)
// Mispredict split (which lever addresses the bub_exu shadow): direction vs indirect
// target vs RAS-miss. Answers "what's left to optimize" before building a predictor.
longint unsigned bpp_mispred_dir      = 0;  // conditional-branch direction  -> gshare/TAGE
longint unsigned bpp_mispred_ind      = 0;  // indirect JALR target          -> indirect-BTB
longint unsigned bpp_mispred_ret      = 0;  // predicted return missed        -> deeper RAS
// Phase-0.c: attribute each late-redirect bubble (bub_bp) to the steerability
// class of the head branch that caused the redirect -> ceiling per predecode phase.
longint unsigned bpp_bpredir_safe  = 0; // late redirect: head safe (BTB-miss/BHT-gate addressable)
longint unsigned bpp_bpredir_rvclo = 0; // ... rvc_low       (Phase-1 predecode addressable)
longint unsigned bpp_bpredir_rviun = 0; // ... rvi_unaligned  (Phase-2 straddle addressable)
longint unsigned bpp_bub_bp_safe   = 0; // bub_bp cycles owned by a safe redirect
longint unsigned bpp_bub_bp_rvclo  = 0; // ... by an rvc_low redirect
longint unsigned bpp_bub_bp_rviun  = 0; // ... by an rvi_unaligned redirect
int unsigned     bpp_bp_class      = 0; // class owning the current bp shadow (0 safe,1 rvclo,2 rviun)

// Phase-0 (fetch depth): fetch-supply attribution. Independent of the predictor.
// Splits frontend starvation into the mechanism that would fix it:
//   - LATENCY-bound : queue empty but a fetch is already in flight -> deeper queue /
//                     wider fetch (more outstanding hides IMEM latency)
//   - ISSUE-starved : queue empty AND no fetch in flight            -> re-pipeline the
//                     request issue (Faza 2): we failed to keep a request outstanding
//   - QRES-blocked  : in FETCH, would request but the queue reservation
//                     (~q_has_free_slots) forbids it                -> deeper queue directly
longint unsigned bpp_q_empty        = 0; // cycles queue empty
longint unsigned bpp_req_block_qres = 0; // FETCH & ~pnd_full & ~q_has_free_slots
longint unsigned bpp_req_block_pnd  = 0; // FETCH & pending-txn counter saturated
longint unsigned bpp_bub_lat        = 0; // fe bubble & q empty & a txn pending (latency-bound)
longint unsigned bpp_bub_issue      = 0; // fe bubble & q empty & no txn pending (issue-starved)
longint unsigned bpp_pnd_hist [0:7] = '{default:0}; // histogram of valid pending-txn count

always_ff @(posedge clk) begin
    if (rst_n) begin
        // steerability class of the current IFU head branch (fetch-side view)
        automatic logic          bpp_h_rvc = i_top.i_core_top.i_pipe_top.i_pipe_ifu.q_head_is_rvc;
        automatic logic          bpp_h_p1  = i_top.i_core_top.i_pipe_top.i_pipe_ifu.ifu_head_pc[1];
        automatic int unsigned   bpp_h_cls = (~(bpp_h_p1 ^ bpp_h_rvc)) ? 0 : ((bpp_h_rvc & ~bpp_h_p1) ? 1 : 2);
        // Phase-0 fetch-supply sampling (predictor-independent)
        automatic logic          fs_qempty  = i_top.i_core_top.i_pipe_top.i_pipe_ifu.q_is_empty;
        automatic logic          fs_qfree   = i_top.i_core_top.i_pipe_top.i_pipe_ifu.q_has_free_slots;
        automatic logic          fs_pndfull = i_top.i_core_top.i_pipe_top.i_pipe_ifu.imem_pnd_txns_q_full;
        automatic logic          fs_infetch = i_top.i_core_top.i_pipe_top.i_pipe_ifu.ifu_fsm_fetch;
        automatic logic          fs_pndnz   = |i_top.i_core_top.i_pipe_top.i_pipe_ifu.imem_pnd_txns_cnt;
        automatic logic [2:0]    fs_vdpnd   = i_top.i_core_top.i_pipe_top.i_pipe_ifu.imem_vd_pnd_txns_cnt[2:0];
        bpp_cycles <= bpp_cycles + 1;
        // Phase-0 fetch-supply attribution
        if (fs_qempty)                              bpp_q_empty        <= bpp_q_empty        + 1;
        if (fs_infetch & ~fs_pndfull & ~fs_qfree)   bpp_req_block_qres <= bpp_req_block_qres + 1;
        if (fs_infetch & fs_pndfull)                bpp_req_block_pnd  <= bpp_req_block_pnd  + 1;
        bpp_pnd_hist[fs_vdpnd] <= bpp_pnd_hist[fs_vdpnd] + 1;
        if (i_top.i_core_top.i_pipe_top.idu2ifu_rdy &
            ~i_top.i_core_top.i_pipe_top.ifu2idu_vd & fs_qempty) begin
            if (fs_pndnz) bpp_bub_lat   <= bpp_bub_lat   + 1;
            else          bpp_bub_issue <= bpp_bub_issue + 1;
        end
`ifdef SCR1_BP_HEADPC
        // Retired-PC trace: one line per retired instruction. This is the
        // ARCHITECTURAL stream and MUST be bit-identical baseline vs feature (the
        // predictor only changes timing, never the executed instructions). Diff the
        // two RPC traces; the first divergence pinpoints the exact retire where a
        // predecode squash let a wrong instruction slip in. (rvclo/rviun bring-up)
        if (i_top.i_core_top.i_pipe_top.instret)
            $display("RPC %08h", i_top.i_core_top.i_pipe_top.i_pipe_exu.pc_curr_ff);
`endif
`ifdef SCR1_BP_TRACE
        // Stage-2 branch trace: one line per retired CONDITIONAL branch:
        //   BT <hex PC> <actual taken 0/1>
        // Fed to the offline C reference model (bpsim) for direct-accuracy /
        // algorithm comparison (bimodal / gshare / ideal), black-parrot style.
        if (i_top.i_core_top.i_pipe_top.instret
            & i_top.i_core_top.i_pipe_top.i_pipe_exu.exu_queue.branch_req)
            $display("BT %08h %0d",
                i_top.i_core_top.i_pipe_top.i_pipe_exu.pc_curr_ff,
                i_top.i_core_top.i_pipe_top.i_pipe_exu.branch_taken);
`endif
        if (i_top.i_core_top.i_pipe_top.instret)
            bpp_instret <= bpp_instret + 1;
        if (i_top.i_core_top.i_pipe_top.instret &
            (i_top.i_core_top.i_pipe_top.i_pipe_exu.exu_queue.branch_req |
             i_top.i_core_top.i_pipe_top.i_pipe_exu.exu_queue.jump_req))
            bpp_branches <= bpp_branches + 1;
        // classify each retired TAKEN transfer by steerability (rvc, pc[1])
        if (i_top.i_core_top.i_pipe_top.instret &
            i_top.i_core_top.i_pipe_top.i_pipe_exu.jb_taken) begin
            automatic logic rvc = i_top.i_core_top.i_pipe_top.i_pipe_exu.exu_queue.instr_rvc;
            automatic logic p1  = i_top.i_core_top.i_pipe_top.i_pipe_exu.pc_curr_ff[1];
            bpp_taken_total <= bpp_taken_total + 1;
            if (~(p1 ^ rvc))       bpp_taken_safe  <= bpp_taken_safe  + 1; // ends on word boundary
            else if (rvc & ~p1)    bpp_taken_rvclo <= bpp_taken_rvclo + 1; // RVC low half
            else                   bpp_taken_rviun <= bpp_taken_rviun + 1; // RVI odd half
        end
`ifdef SCR1_BPRED_EN
        if (i_top.i_core_top.i_pipe_top.instret &
            i_top.i_core_top.i_pipe_top.i_pipe_exu.bp_mispredict)
            bpp_mispred <= bpp_mispred + 1;
        // classify the mispredict by the lever that would fix it (retired only)
        if (i_top.i_core_top.i_pipe_top.instret & i_top.i_core_top.i_pipe_top.i_pipe_exu.bp_mispred_dir)
            bpp_mispred_dir <= bpp_mispred_dir + 1;
        if (i_top.i_core_top.i_pipe_top.instret & i_top.i_core_top.i_pipe_top.i_pipe_exu.bp_mispred_ind)
            bpp_mispred_ind <= bpp_mispred_ind + 1;
        if (i_top.i_core_top.i_pipe_top.instret & i_top.i_core_top.i_pipe_top.i_pipe_exu.bp_mispred_ret)
            bpp_mispred_ret <= bpp_mispred_ret + 1;
`endif // SCR1_BPRED_EN
`ifdef SCR1_BP_BTB
        // B2: count committed BTB-steered branches (early redirect, no flush)
        if (i_top.i_core_top.i_pipe_top.i_pipe_ifu.bp_steer_commit)
            bpp_btb_correct <= bpp_btb_correct + 1;
        // ... and steered branches the BHT then calls not-taken (misfetch flush)
        if (i_top.i_core_top.i_pipe_top.i_pipe_ifu.bp_steer_misfetch)
            bpp_steer_misfetch <= bpp_steer_misfetch + 1;
`ifdef SCR1_BP_RVIUN
        if (i_top.i_core_top.i_pipe_top.i_pipe_ifu.btb_straddle_arm)
            bpp_straddle_arm <= bpp_straddle_arm + 1;
        if (i_top.i_core_top.i_pipe_top.i_pipe_ifu.bp_straddle_squash)
            bpp_straddle_commit <= bpp_straddle_commit + 1;
`endif // SCR1_BP_RVIUN
`ifdef SCR1_BP_RVCLO
        if (i_top.i_core_top.i_pipe_top.i_pipe_ifu.bp_rvclo_squash)
            bpp_rvclo_commit <= bpp_rvclo_commit + 1;
`endif // SCR1_BP_RVCLO
`ifdef SCR1_BP_IBTB
        if (i_top.i_core_top.i_pipe_top.instret & i_top.i_core_top.i_pipe_top.i_pipe_exu.ibtb_hit)
            bpp_ibtb_hit <= bpp_ibtb_hit + 1;
`endif // SCR1_BP_IBTB
`endif // SCR1_BP_BTB
        // --- redirect events + shadow windows (Phase-0.b) ---
`ifdef SCR1_BPRED_EN
        if (i_top.i_core_top.i_pipe_top.i_pipe_ifu.bp_redirect_req) begin
            bpp_bp_redir <= bpp_bp_redir + 1;
            bpp_bp_shadow <= BPP_W;
            bpp_bp_class  <= bpp_h_cls; // remember cause for the shadow cycles
            case (bpp_h_cls)
                0: bpp_bpredir_safe  <= bpp_bpredir_safe  + 1;
                1: bpp_bpredir_rvclo <= bpp_bpredir_rvclo + 1;
                default: bpp_bpredir_rviun <= bpp_bpredir_rviun + 1;
            endcase
        end else if (bpp_bp_shadow != 0)
            bpp_bp_shadow <= bpp_bp_shadow - 1;
`endif // SCR1_BPRED_EN
        if (i_top.i_core_top.i_pipe_top.i_pipe_ifu.exu2ifu_pc_new_req_i) begin
            bpp_exu_redir <= bpp_exu_redir + 1;
            bpp_exu_shadow <= BPP_W;
        end else if (bpp_exu_shadow != 0)
            bpp_exu_shadow <= bpp_exu_shadow - 1;
        // --- classify each bubble cycle by nearest redirect cause ---
        if (i_top.i_core_top.i_pipe_top.idu2ifu_rdy &
            ~i_top.i_core_top.i_pipe_top.ifu2idu_vd) begin
            bpp_fe_bubble <= bpp_fe_bubble + 1;
`ifdef SCR1_BPRED_EN
            if (i_top.i_core_top.i_pipe_top.i_pipe_ifu.bp_redirect_req | (bpp_bp_shadow != 0)) begin
                automatic int unsigned bpp_own =
                    i_top.i_core_top.i_pipe_top.i_pipe_ifu.bp_redirect_req ? bpp_h_cls : bpp_bp_class;
                bpp_bub_bp <= bpp_bub_bp + 1;
                case (bpp_own)
                    0: bpp_bub_bp_safe  <= bpp_bub_bp_safe  + 1;
                    1: bpp_bub_bp_rvclo <= bpp_bub_bp_rvclo + 1;
                    default: bpp_bub_bp_rviun <= bpp_bub_bp_rviun + 1;
                endcase
            end else
`endif // SCR1_BPRED_EN
            if (i_top.i_core_top.i_pipe_top.i_pipe_ifu.exu2ifu_pc_new_req_i | (bpp_exu_shadow != 0))
                bpp_bub_exu <= bpp_bub_exu + 1;
            else
                bpp_bub_other <= bpp_bub_other + 1;
        end
    end
end

final begin
    $display("BP_PROFILE cycles=%0d instret=%0d branches=%0d mispred=%0d fe_bubble=%0d",
             bpp_cycles, bpp_instret, bpp_branches, bpp_mispred, bpp_fe_bubble);
    $display("BP_PROFILE2 bp_redir=%0d exu_redir=%0d bub_bp=%0d bub_exu=%0d bub_other=%0d",
             bpp_bp_redir, bpp_exu_redir, bpp_bub_bp, bpp_bub_exu, bpp_bub_other);
`ifdef SCR1_BP_BTB
    $display("BP_PROFILE3 btb_steer_commit=%0d steer_misfetch=%0d", bpp_btb_correct, bpp_steer_misfetch);
`ifdef SCR1_BP_RVIUN
    $display("BP_PROFILE_STRADDLE arm=%0d commit=%0d", bpp_straddle_arm, bpp_straddle_commit);
`endif // SCR1_BP_RVIUN
`ifdef SCR1_BP_RVCLO
    $display("BP_PROFILE_RVCLO commit=%0d", bpp_rvclo_commit);
`endif // SCR1_BP_RVCLO
`ifdef SCR1_BP_IBTB
    $display("BP_PROFILE_IBTB hit=%0d", bpp_ibtb_hit);
`endif // SCR1_BP_IBTB
`endif // SCR1_BP_BTB
    $display("BP_MISPRED_SPLIT total=%0d dir=%0d indirect=%0d ras_miss=%0d",
             bpp_mispred, bpp_mispred_dir, bpp_mispred_ind, bpp_mispred_ret);
    $display("BP_PROFILE4 taken_total=%0d safe=%0d rvc_low=%0d rvi_unaligned=%0d",
             bpp_taken_total, bpp_taken_safe, bpp_taken_rvclo, bpp_taken_rviun);
    $display("BP_PROFILE5 bpredir[safe=%0d rvclo=%0d rviun=%0d] bub_bp[safe=%0d rvclo=%0d rviun=%0d]",
             bpp_bpredir_safe, bpp_bpredir_rvclo, bpp_bpredir_rviun,
             bpp_bub_bp_safe, bpp_bub_bp_rvclo, bpp_bub_bp_rviun);
    // Phase-0 fetch-supply: latency-bound vs issue-starved vs queue-reservation-blocked
    $display("BP_FETCH q_empty=%0d req_block_qres=%0d req_block_pnd=%0d bub_lat=%0d bub_issue=%0d",
             bpp_q_empty, bpp_req_block_qres, bpp_req_block_pnd, bpp_bub_lat, bpp_bub_issue);
    $display("BP_FETCH_PND hist[0..4]=%0d %0d %0d %0d %0d",
             bpp_pnd_hist[0], bpp_pnd_hist[1], bpp_pnd_hist[2], bpp_pnd_hist[3], bpp_pnd_hist[4]);
end
`endif // SCR1_BP_PROFILE


//-------------------------------------------------------------------------------
// 4-state xsim hygiene for the BTB-without-BHT configurations (CFG-06/07/08).
// The RTL declares btb_bht_valid_fetch / btb_bht_taken_fetch under SCR1_BP_BTB but
// drives them only from the BHT instance inside SCR1_BP_DYNAMIC. With BTB on and
// DYNAMIC off they are undriven: 2-state Verilator reads 0, 4-state xsim reads X,
// and the X propagates through btb_dir_ok -> btb_steer_req -> imem_addr_next.
// Tie them to the intended "no BHT direction" value (0) from the testbench only;
// no repository RTL is modified. This does not affect any all-on build.
//-------------------------------------------------------------------------------
`ifdef SCR1_BP_BTB
`ifndef SCR1_BP_DYNAMIC
initial begin
    force `PIFU.btb_bht_valid_fetch = 1'b0;
    force `PIFU.btb_bht_taken_fetch = 1'b0;
end
`endif // SCR1_BP_DYNAMIC
`endif // SCR1_BP_BTB

//-------------------------------------------------------------------------------
// General predictor harness tap: observation-only probes of the committed IFU/EXU.
//-------------------------------------------------------------------------------
pred_if pred_vif (clk);
assign pred_vif.rst_n          = rst_n;
assign pred_vif.head_pc        = `PIFU.ifu_head_pc;
assign pred_vif.head_instr     = `PIFU.ifu2idu_instr_o;
assign pred_vif.head_rvc       = `PIFU.q_head_is_rvc;
assign pred_vif.head_vd        = `PIFU.ifu2idu_vd_o;
assign pred_vif.head_rdy       = `PIFU.idu2ifu_rdy_i;
assign pred_vif.head_err       = `PIFU.ifu2idu_imem_err_o;
assign pred_vif.head_consumed  = `PIFU.bp_instr_consumed;
assign pred_vif.btf_taken      = `PIFU.bp_predict_taken;
assign pred_vif.btf_pc         = `PIFU.bp_predict_pc;
assign pred_vif.btf_is_branch  = `PIFU.bp_is_branch;
// Configuration-aware taps: the RTL declares/assigns the probes below only under the
// same macros that gate the predictor structures. When a structure is compiled out
// the pred_if field is tied to 0 (never X) so the RM-01 monitor and coverage model
// see a deterministic "structure absent" value instead of failing elaboration
// (VRFC 10-2991) or comparing X.
`ifdef SCR1_BP_DYNAMIC
assign pred_vif.bht_valid      = `PIFU.bht_valid;
assign pred_vif.bht_taken      = `PIFU.bht_taken;
`ifdef SCR1_BP_BTB
assign pred_vif.bht_valid2     = `PIFU.btb_bht_valid_fetch;
assign pred_vif.bht_taken2     = `PIFU.btb_bht_taken_fetch;
`else // SCR1_BP_BTB
assign pred_vif.bht_valid2     = 1'b0;
assign pred_vif.bht_taken2     = 1'b0;
`endif // SCR1_BP_BTB
`else // SCR1_BP_DYNAMIC
assign pred_vif.bht_valid      = 1'b0;
assign pred_vif.bht_taken      = 1'b0;
assign pred_vif.bht_valid2     = 1'b0;
assign pred_vif.bht_taken2     = 1'b0;
`endif // SCR1_BP_DYNAMIC
assign pred_vif.fetch_pc       = {`PIFU.imem_addr_ff, 2'b00};
`ifdef SCR1_BP_BTB
assign pred_vif.btb_hit        = `PIFU.btb_hit_fetch;
assign pred_vif.btb_safe       = `PIFU.btb_safe_fetch;
assign pred_vif.btb_is_cond    = `PIFU.btb_is_cond_fetch;
assign pred_vif.btb_rvclo      = `PIFU.btb_rvclo_fetch;
assign pred_vif.btb_target     = `PIFU.btb_target_fetch;
assign pred_vif.btb_bht_index  = `PIFU.btb_bht_index_fetch;
assign pred_vif.btb_steer_req  = `PIFU.btb_steer_req;
assign pred_vif.straddle_pend  = `PIFU.straddle_pend_ff;
assign pred_vif.bp_steer_commit= `PIFU.bp_steer_commit;
assign pred_vif.bp_steer_misfetch = `PIFU.bp_steer_misfetch;
`else // SCR1_BP_BTB
assign pred_vif.btb_hit        = 1'b0;
assign pred_vif.btb_safe       = 1'b0;
assign pred_vif.btb_is_cond    = 1'b0;
assign pred_vif.btb_rvclo      = 1'b0;
assign pred_vif.btb_target     = 32'h0;
assign pred_vif.btb_bht_index  = 32'h0;
assign pred_vif.btb_steer_req  = 1'b0;
assign pred_vif.straddle_pend  = 1'b0;
assign pred_vif.bp_steer_commit= 1'b0;
assign pred_vif.bp_steer_misfetch = 1'b0;
`endif // SCR1_BP_BTB
`ifdef SCR1_BP_BTB
assign pred_vif.entered_high   = `PIFU.entered_high_ff;
`else // SCR1_BP_BTB
assign pred_vif.entered_high   = 1'b0;
`endif // SCR1_BP_BTB
`ifdef SCR1_BP_IBTB
assign pred_vif.ibtb_hit       = `PIFU.ibtb_hit_head;
assign pred_vif.ibtb_target    = `PIFU.ibtb_target;
`else // SCR1_BP_IBTB
assign pred_vif.ibtb_hit       = 1'b0;
assign pred_vif.ibtb_target    = 32'h0;
`endif // SCR1_BP_IBTB
`ifdef SCR1_BP_RAS_EN
assign pred_vif.ras_valid      = `PIFU.ras_top_valid;
assign pred_vif.ras_top        = `PIFU.ras_top;
assign pred_vif.ras_push       = `PIFU.ras_push;
assign pred_vif.ras_pop        = `PIFU.ras_pop;
assign pred_vif.ras_link       = `PIFU.ras_link;
`else // SCR1_BP_RAS_EN
assign pred_vif.ras_valid      = 1'b0;
assign pred_vif.ras_top        = 32'h0;
assign pred_vif.ras_push       = 1'b0;
assign pred_vif.ras_pop        = 1'b0;
assign pred_vif.ras_link       = 32'h0;
`endif // SCR1_BP_RAS_EN
assign pred_vif.bp_any_taken   = `PIFU.bp_any_taken;
assign pred_vif.bp_any_target  = `PIFU.bp_any_target;
assign pred_vif.bp_redirect_req= `PIFU.bp_redirect_req;
assign pred_vif.handshake     = `PIFU.imem_handshake_done;
assign pred_vif.fsm_fetch     = `PIFU.ifu_fsm_fetch;
assign pred_vif.pc_new_req_i2 = `PIFU.pc_new_req_i2;
`ifdef SCR1_BP_DYNAMIC
assign pred_vif.bht_upd_vd     = `PIFU.exu2ifu_bp_upd_vd_i;
assign pred_vif.bht_upd_index  = `PIFU.exu2ifu_bp_upd_index_i;
assign pred_vif.bht_upd_taken  = `PIFU.exu2ifu_bp_upd_taken_i;
`else // SCR1_BP_DYNAMIC
assign pred_vif.bht_upd_vd     = 1'b0;
assign pred_vif.bht_upd_index  = 32'h0;
assign pred_vif.bht_upd_taken  = 1'b0;
`endif // SCR1_BP_DYNAMIC
`ifdef SCR1_BP_BTB
assign pred_vif.btb_upd_vd     = `PIFU.exu2ifu_bp_btb_upd_vd_i;
assign pred_vif.btb_upd_pc     = `PIFU.exu2ifu_bp_btb_upd_pc_i;
assign pred_vif.btb_upd_target = `PIFU.exu2ifu_bp_btb_upd_target_i;
assign pred_vif.btb_upd_safe   = `PIFU.exu2ifu_bp_btb_upd_safe_i;
assign pred_vif.btb_upd_is_cond= `PIFU.exu2ifu_bp_btb_upd_is_cond_i;
assign pred_vif.btb_upd_rvclo  = `PIFU.exu2ifu_bp_btb_upd_rvclo_i;
`else // SCR1_BP_BTB
assign pred_vif.btb_upd_vd     = 1'b0;
assign pred_vif.btb_upd_pc     = 32'h0;
assign pred_vif.btb_upd_target = 32'h0;
assign pred_vif.btb_upd_safe   = 1'b0;
assign pred_vif.btb_upd_is_cond= 1'b0;
assign pred_vif.btb_upd_rvclo  = 1'b0;
`endif // SCR1_BP_BTB
`ifdef SCR1_BP_IBTB
assign pred_vif.ibtb_upd_vd    = `PIFU.exu2ifu_bp_ibtb_upd_vd_i;
assign pred_vif.ibtb_upd_pc    = `PIFU.exu2ifu_bp_ibtb_upd_pc_i;
assign pred_vif.ibtb_upd_target= `PIFU.exu2ifu_bp_ibtb_upd_target_i;
`else // SCR1_BP_IBTB
assign pred_vif.ibtb_upd_vd    = 1'b0;
assign pred_vif.ibtb_upd_pc    = 32'h0;
assign pred_vif.ibtb_upd_target= 32'h0;
`endif // SCR1_BP_IBTB
assign pred_vif.exu_redirect   = `PIFU.exu2ifu_pc_new_req_i;
assign pred_vif.exu_redirect_pc= `PIFU.exu2ifu_pc_new_i;
assign pred_vif.exu_pc         = `PEXU.pc_curr_ff;
assign pred_vif.jb_taken       = `PEXU.jb_taken;
assign pred_vif.jb_new_pc      = `PEXU.jb_new_pc;
assign pred_vif.mispredict     = `PEXU.bp_mispredict;

//-------------------------------------------------------------------------------
// SVA observation probes (BPU-A-012..036): observation only, added for bp_core_assertions.
//-------------------------------------------------------------------------------
// IFU queue / steer datapath
assign pred_vif.q_is_empty      = `PIFU.q_is_empty;
assign pred_vif.q_flush_req     = `PIFU.q_flush_req;
assign pred_vif.q_rd_vd         = `PIFU.q_rd_vd;
assign pred_vif.q_rd_hword      = `PIFU.q_rd_hword;
assign pred_vif.q_rd_none       = `PIFU.q_rd_none;
assign pred_vif.q_rd_squash     = `PIFU.q_rd_squash;
assign pred_vif.q_rd_squash3    = `PIFU.q_rd_squash3;
assign pred_vif.q_rptr          = `PIFU.q_rptr;
assign pred_vif.q_wptr          = `PIFU.q_wptr;
assign pred_vif.q_rptr_next     = `PIFU.q_rptr_next;
assign pred_vif.q_wptr_next     = `PIFU.q_wptr_next;
assign pred_vif.q_ocpd_h        = `PIFU.q_ocpd_h;
assign pred_vif.q_wr_en         = `PIFU.q_wr_en;
assign pred_vif.q_wr_full       = `PIFU.q_wr_full;
assign pred_vif.q_wr_none       = `PIFU.q_wr_none;
`ifdef SCR1_BP_BTB
assign pred_vif.q_steered_head         = `PIFU.q_steered_head;
assign pred_vif.q_steered_rvclo_head   = `PIFU.q_steered_rvclo_head;
assign pred_vif.steer_resp              = `PIFU.steer_resp;
assign pred_vif.steer_rvclo_resp        = `PIFU.steer_rvclo_resp;
assign pred_vif.steer_unal_resp         = `PIFU.steer_unal_resp;
assign pred_vif.straddle_tgt_unal_resp  = `PIFU.straddle_tgt_unal_resp;
assign pred_vif.btb_dir_ok              = `PIFU.btb_dir_ok;
assign pred_vif.btb_rvclo_fetch         = `PIFU.btb_rvclo_fetch;
assign pred_vif.bp_rvclo_pos            = `PIFU.bp_rvclo_pos;
assign pred_vif.bp_straddle_pos         = `PIFU.bp_straddle_pos;
assign pred_vif.bp_rvclo_squash         = `PIFU.bp_rvclo_squash;
assign pred_vif.bp_straddle_squash      = `PIFU.bp_straddle_squash;
assign pred_vif.bp_seq_pc               = `PIFU.bp_seq_pc;
`ifdef SCR1_BP_RVIUN
assign pred_vif.q_steered_straddle_head= `PIFU.q_steered_straddle_head;
assign pred_vif.steer_straddle_resp     = `PIFU.steer_straddle_resp;
assign pred_vif.btb_straddle_steerable  = `PIFU.btb_straddle_steerable;
assign pred_vif.btb_straddle_arm        = `PIFU.btb_straddle_arm;
assign pred_vif.straddle_apply          = `PIFU.straddle_apply;
assign pred_vif.straddle_pend_tgt       = `PIFU.straddle_pend_tgt_ff;
assign pred_vif.straddle_pend_unal      = `PIFU.straddle_pend_unal_ff;
`else // SCR1_BP_RVIUN
assign pred_vif.q_steered_straddle_head= 1'b0;
assign pred_vif.steer_straddle_resp     = 1'b0;
assign pred_vif.btb_straddle_steerable  = 1'b0;
assign pred_vif.btb_straddle_arm        = 1'b0;
assign pred_vif.straddle_apply          = 1'b0;
assign pred_vif.straddle_pend_tgt       = 30'h0;
assign pred_vif.straddle_pend_unal      = 1'b0;
`endif // SCR1_BP_RVIUN
`else // SCR1_BP_BTB
assign pred_vif.q_steered_head         = 1'b0;
assign pred_vif.q_steered_rvclo_head   = 1'b0;
assign pred_vif.q_steered_straddle_head= 1'b0;
assign pred_vif.steer_resp              = 1'b0;
assign pred_vif.steer_rvclo_resp        = 1'b0;
assign pred_vif.steer_straddle_resp     = 1'b0;
assign pred_vif.steer_unal_resp         = 1'b0;
assign pred_vif.straddle_tgt_unal_resp  = 1'b0;
assign pred_vif.btb_dir_ok              = 1'b0;
assign pred_vif.btb_rvclo_fetch         = 1'b0;
assign pred_vif.btb_straddle_steerable  = 1'b0;
assign pred_vif.btb_straddle_arm        = 1'b0;
assign pred_vif.straddle_apply          = 1'b0;
assign pred_vif.straddle_pend_tgt       = 30'h0;
assign pred_vif.straddle_pend_unal      = 1'b0;
assign pred_vif.bp_rvclo_pos            = 1'b0;
assign pred_vif.bp_straddle_pos         = 1'b0;
assign pred_vif.bp_rvclo_squash         = 1'b0;
assign pred_vif.bp_straddle_squash      = 1'b0;
assign pred_vif.bp_seq_pc               = 32'h0;
`endif // SCR1_BP_BTB
assign pred_vif.imem_resp_received      = `PIFU.imem_resp_received;
assign pred_vif.imem_resp_vd            = `PIFU.imem_resp_vd;
assign pred_vif.new_pc_unaligned        = `PIFU.new_pc_unaligned_ff;
assign pred_vif.new_pc_unaligned_next   = `PIFU.new_pc_unaligned_next;
assign pred_vif.stop_fetch              = `PIFU.pipe2ifu_stop_fetch_i;
assign pred_vif.imem_err_stop           = `PIFU.imem_resp_er_discard_pnd;
localparam int BP_SVA_QH = 2 * SCR1_IFU_QUEUE_SIZE_WORD;
for (genvar gi = 0; gi < 16; gi++) begin : g_qsteer_vec
    if (gi < BP_SVA_QH) begin : g_on
`ifdef SCR1_BP_BTB
        assign pred_vif.q_steered_vec[gi]          = `PIFU.q_steered[gi];
        assign pred_vif.q_steered_rvclo_vec[gi]    = `PIFU.q_steered_rvclo[gi];
`ifdef SCR1_BP_RVIUN
        assign pred_vif.q_steered_straddle_vec[gi] = `PIFU.q_steered_straddle[gi];
`else // SCR1_BP_RVIUN
        assign pred_vif.q_steered_straddle_vec[gi] = 1'b0;
`endif // SCR1_BP_RVIUN
`else // SCR1_BP_BTB
        assign pred_vif.q_steered_vec[gi]          = 1'b0;
        assign pred_vif.q_steered_rvclo_vec[gi]    = 1'b0;
        assign pred_vif.q_steered_straddle_vec[gi] = 1'b0;
`endif // SCR1_BP_BTB
    end else begin : g_off
        assign pred_vif.q_steered_vec[gi]          = 1'b0;
        assign pred_vif.q_steered_rvclo_vec[gi]    = 1'b0;
        assign pred_vif.q_steered_straddle_vec[gi] = 1'b0;
    end
end
// IFU steer-class internals (configuration-gated; 0 when the structure is absent)
assign pred_vif.pc_new_i2               = `PIFU.pc_new_i2;
`ifdef SCR1_BP_RAS_EN
assign pred_vif.ras_predict_vd          = `PIFU.ras_predict_vd;
`else // SCR1_BP_RAS_EN
assign pred_vif.ras_predict_vd          = 1'b0;
`endif // SCR1_BP_RAS_EN
`ifdef SCR1_BP_IBTB
assign pred_vif.ibtb_predict_vd         = `PIFU.ibtb_predict_vd;
`else // SCR1_BP_IBTB
assign pred_vif.ibtb_predict_vd         = 1'b0;
`endif // SCR1_BP_IBTB
// EXU resolve / train / redirect internals
assign pred_vif.exu_queue_vd            = `PEXU.exu_queue_vd;
assign pred_vif.exu_branch_req          = `PEXU.exu_queue.branch_req;
assign pred_vif.exu_jump_req            = `PEXU.exu_queue.jump_req;
assign pred_vif.exu_sum2_op             = `PEXU.exu_queue.sum2_op;
assign pred_vif.exu_instr_rvc           = `PEXU.exu_queue.instr_rvc;
assign pred_vif.exu_exc_req             = `PEXU.exu_exc_req;
assign pred_vif.instret                 = `PEXU.exu2pipe_instret_o;
`ifdef SCR1_BP_DYNAMIC
assign pred_vif.exu_bp_index            = {{(32-SCR1_BP_BHT_IDX_W){1'b0}}, `PEXU.exu_bp_index};
assign pred_vif.exu_bp_predicted_taken  = `PEXU.exu_bp_predicted_taken;
`else // SCR1_BP_DYNAMIC
assign pred_vif.exu_bp_index            = 32'h0;
assign pred_vif.exu_bp_predicted_taken  = 1'b0;
`endif // SCR1_BP_DYNAMIC
`ifdef SCR1_BP_RAS_EN
assign pred_vif.exu_bp_ras_vd           = `PEXU.exu_bp_ras_vd;
assign pred_vif.exu_bp_ras_target       = `PEXU.exu_bp_ras_target;
`else // SCR1_BP_RAS_EN
assign pred_vif.exu_bp_ras_vd           = 1'b0;
assign pred_vif.exu_bp_ras_target       = 32'h0;
`endif // SCR1_BP_RAS_EN
`ifdef SCR1_BP_IBTB
assign pred_vif.exu_bp_ibtb_vd          = `PEXU.exu_bp_ibtb_vd;
assign pred_vif.exu_bp_ibtb_target      = `PEXU.exu_bp_ibtb_target;
`else // SCR1_BP_IBTB
assign pred_vif.exu_bp_ibtb_vd          = 1'b0;
assign pred_vif.exu_bp_ibtb_target      = 32'h0;
`endif // SCR1_BP_IBTB
assign pred_vif.exu_inc_pc              = `PEXU.inc_pc;
assign pred_vif.exu_pc_transfer         = `PEXU.pc_curr_transfer;
assign pred_vif.mprf_w_req              = i_top.i_core_top.i_pipe_top.exu2mprf_w_req;
assign pred_vif.csr_w_req               = i_top.i_core_top.i_pipe_top.exu2csr_w_req;
assign pred_vif.dmem_wr                 = i_top.i_core_top.i_pipe_top.pipe2dmem_req_o &&
                                          (i_top.i_core_top.i_pipe_top.pipe2dmem_cmd_o == 1'b1);
assign pred_vif.csr_access_init         = `PEXU.csr_access_init;
// IMEM handshake / protocol
assign pred_vif.imem_req                = `PIFU.ifu2imem_req_o;
assign pred_vif.imem_ack                = `PIFU.imem2ifu_req_ack_i;
assign pred_vif.imem_addr               = `PIFU.ifu2imem_addr_o;
assign pred_vif.imem_pend_cnt           = `PIFU.imem_pnd_txns_cnt;

//-------------------------------------------------------------------------------
// L2 UVM wiring: retire tap, program-load backdoor, config_db, test launch
//-------------------------------------------------------------------------------
rip_if  rip_vif (clk);
prog_if prog_vif(clk);
assign prog_vif.ready = 1'b1;
assign rip_vif.rst_n  = rst_n;
assign rip_vif.a0     = i_top.i_core_top.i_pipe_top.i_pipe_mprf.mprf_int[10];
assign pred_vif.rvfi_valid = rip_vif.valid;

//-------------------------------------------------------------------------------
// Coverage observation probes (CG-01..CG-13): observation only, no DUT drive.
// fetch_instr/fetch_instr_next read the program-image bytes at the current fetch
// word from the TB memory model (used only to classify the fetched transfer).
//-------------------------------------------------------------------------------
logic [31:0] cov_fetch_instr, cov_fetch_instr_next;
always_comb begin
    cov_fetch_instr      = 32'h0;
    cov_fetch_instr_next = 32'h0;
    if (!$isunknown(pred_vif.fetch_pc) && (pred_vif.fetch_pc < (SCR1_MEM_SIZE - 8))) begin
        cov_fetch_instr = {i_memory_tb.memory[pred_vif.fetch_pc + 3],
                           i_memory_tb.memory[pred_vif.fetch_pc + 2],
                           i_memory_tb.memory[pred_vif.fetch_pc + 1],
                           i_memory_tb.memory[pred_vif.fetch_pc + 0]};
        cov_fetch_instr_next = {i_memory_tb.memory[pred_vif.fetch_pc + 7],
                                i_memory_tb.memory[pred_vif.fetch_pc + 6],
                                i_memory_tb.memory[pred_vif.fetch_pc + 5],
                                i_memory_tb.memory[pred_vif.fetch_pc + 4]};
    end
end
assign pred_vif.fetch_instr      = cov_fetch_instr;
assign pred_vif.fetch_instr_next = cov_fetch_instr_next;
assign pred_vif.exu_rd_addr      = `PEXU.exu_queue.rd_addr;
assign pred_vif.exu_rs1_addr     = `PEXU.exu_queue.rs1_addr;
assign pred_vif.exu_take_exc     = `PEXU.exu2csr_take_exc_o;
assign pred_vif.exu_take_irq     = `PEXU.exu2csr_take_irq_o;
assign pred_vif.exu_mret         = `PEXU.exu_queue.mret_req;
assign pred_vif.exu_fencei       = `PEXU.exu_queue.fencei_req;
assign pred_vif.exu_exc_code     = `PEXU.exu2csr_exc_code_o;
assign pred_vif.exu_trap_val     = `PEXU.exu2csr_trap_val_o;
// Real backpressure only (reviewer-4): outstanding IMEM request not yet accepted
// (or DMEM request with AHB not ready). Normal response latency is not a stall.
assign pred_vif.imem_wait        = `PIFU.ifu2imem_req_o & ~`PIFU.imem2ifu_req_ack_i;
assign pred_vif.dmem_wait        = i_top.i_core_top.i_pipe_top.pipe2dmem_req_o &
                                   ~dmem_hready;

// Core-level BPU-A-xxx SVA set (observation only; see bp_core_assertions.sv).
// Instantiated only for the full all-on predictor configuration (see
// TB_BP_CORE_SVA_FULL above). Partial/off configurations still run the core UVM
// env (scoreboard + RM-01 + CG-09 config sampling) with all SVA-relevant probes
// tied to 0, without the full SVA instance; the full SVA set is verified on the
// default all-on build and the all-on configs.
`ifdef TB_BP_CORE_SVA_FULL
bp_core_assertions u_bp_core_assertions (
    .clk  (clk),
    .pred (pred_vif)
);
`endif // TB_BP_CORE_SVA_FULL

`ifdef SCR1_RVFI_TAP
rvfi_tap u_rvfi_tap (
    .clk          (clk),
    .rst_n        (rst_n),
    .instret_i    (i_top.i_core_top.i_pipe_top.instret),
    .pc_i         (i_top.i_core_top.i_pipe_top.i_pipe_exu.pc_curr_ff),
    .pc_new_req_i (i_top.i_core_top.i_pipe_top.new_pc_req),
    .pc_new_i     (i_top.i_core_top.i_pipe_top.new_pc),
    .jb_taken_i   (i_top.i_core_top.i_pipe_top.i_pipe_exu.jb_taken),
    .jb_new_pc_i  (i_top.i_core_top.i_pipe_top.i_pipe_exu.jb_new_pc),
    .instr_rvc_i  (i_top.i_core_top.i_pipe_top.i_pipe_exu.exu_queue.instr_rvc),
    .wb_req_i     (i_top.i_core_top.i_pipe_top.exu2mprf_w_req),
    .rd_addr_i    (i_top.i_core_top.i_pipe_top.exu2mprf_rd_addr),
    .rd_data_i    (i_top.i_core_top.i_pipe_top.exu2mprf_rd_data),
    .exc_i        (i_top.i_core_top.i_pipe_top.exu_exc_req),
    .valid_o      (rip_vif.valid),
    .pc_o         (rip_vif.pc),
    .pc_next_o    (rip_vif.pc_next),
    .rd_addr_o    (rip_vif.rd_addr),
    .rd_wdata_o   (rip_vif.rd_wdata),
    .trap_o       (rip_vif.trap)
);
`endif // SCR1_RVFI_TAP

always_ff @(posedge clk) begin
    if (prog_vif.valid && prog_vif.ready) begin
        i_memory_tb.memory[prog_vif.addr + 0] <= prog_vif.data[7:0];
        i_memory_tb.memory[prog_vif.addr + 1] <= prog_vif.data[15:8];
        i_memory_tb.memory[prog_vif.addr + 2] <= prog_vif.data[23:16];
        i_memory_tb.memory[prog_vif.addr + 3] <= prog_vif.data[31:24];
    end
end


//-------------------------------------------------------------------------------
// B10 (BPU-T-B10 / TP-063 / F-026): pipeline trace capture + final table dump.
// Opt-in via +BP_TRACE=<path>; pure observation (no DUT drive, no RTL change).
// Enabled only for the full all-on predictor build (TB_BP_CORE_SVA_FULL), where all
// five leaf instances and the BHT/BTB/IBTB/RAS tables exist.
//
// Record semantics (matches the L1 bp_cycle scoreboard contract):
//   * update inputs and rst_n are sampled in the active region of @(posedge clk)
//     (pre-edge values applied by this edge);
//   * query/read inputs and all leaf outputs are sampled at posedge + 1 ns
//     (post-edge values, i.e. the cycle seen by the next edge, as in the core).
// A replay item therefore applies the captured update on its posedge and reads the
// captured query inputs with the updated state: exact core-edge semantics.
// Each 32-bit value is written zero-extended in binary (%b) so 4-state X/Z survives
// the text round-trip bit-exactly (no hex-nibble x collapse).
// Line format:
//   C <cycle> <rst_n> <25 inputs> <17 outputs>          (all fields 32-bit binary)
//   inputs : BHT rindex rindex2 upd_vd upd_index upd_taken;
//            BTB query_pc upd_vd upd_pc upd_target upd_safe upd_is_cond upd_rvclo;
//            IBTB query_pc upd_vd upd_pc upd_target;
//            RAS flush push pop data_i;
//            BTFN instr pc vd bht_valid bht_taken
//   outputs: BHT valid taken valid2 taken2;
//            BTB hit target safe is_cond rvclo bht_index;
//            IBTB hit target; RAS valid data_o;
//            BTFN predict_taken predict_pc is_branch
//   T BHT  <idx> <valid> <sat>
//   T BTB  <idx> <valid> <tag> <target> <safe> <is_cond> <rvclo> <bht_index>
//   T IBTB <idx> <valid> <tag> <target>
//   T RAS  <idx> <valid> <ra>
//   E cycles=<n>
//-------------------------------------------------------------------------------
`ifdef TB_BP_CORE_SVA_FULL
integer      b10_fd = 0;
string       b10_path;
int unsigned b10_cyc = 0;
logic        b10_pre_rst;
logic        b10_pre_bht_upd_vd, b10_pre_bht_upd_taken;
logic [31:0] b10_pre_bht_upd_index;
logic        b10_pre_btb_upd_vd, b10_pre_btb_upd_safe, b10_pre_btb_upd_is_cond, b10_pre_btb_upd_rvclo;
logic [31:0] b10_pre_btb_upd_pc, b10_pre_btb_upd_target;
logic        b10_pre_ibtb_upd_vd;
logic [31:0] b10_pre_ibtb_upd_pc, b10_pre_ibtb_upd_target;
logic        b10_pre_ras_flush, b10_pre_ras_push, b10_pre_ras_pop;
logic [31:0] b10_pre_ras_data_i;

initial begin : b10_trace_capture
    if ($value$plusargs("BP_TRACE=%s", b10_path)) begin
        b10_fd = $fopen(b10_path, "w");
        if (b10_fd == 0) $fatal(1, "BP_TRACE: cannot open %s", b10_path);
        $fwrite(b10_fd, "# BP_TRACE v1 b10 core-trace fields=43 (1 rst + 25 inputs + 17 outputs), 32-bit binary tokens; X/Z bit-exact\n");
        $fwrite(b10_fd, "# C <cycle> <rst_n> [BHT rindex rindex2 upd_vd upd_index upd_taken] [BTB query_pc upd_vd upd_pc upd_target upd_safe upd_is_cond upd_rvclo] [IBTB query_pc upd_vd upd_pc upd_target] [RAS flush push pop data_i] [BTFN instr pc vd bht_valid bht_taken] [BHT valid taken valid2 taken2] [BTB hit target safe is_cond rvclo bht_index] [IBTB hit target] [RAS valid data_o] [BTFN predict_taken predict_pc is_branch]\n");
        $fwrite(b10_fd, "# T <BHT|BTB|IBTB|RAS> <idx> <fields...> ; E cycles=<n>\n");
        forever begin
            @(posedge clk);
            b10_pre_rst              = rst_n;
            b10_pre_bht_upd_vd       = `PIFU.i_bht.bht_upd_vd_i;
            b10_pre_bht_upd_index    = {{(32-SCR1_BP_BHT_IDX_W){1'b0}}, `PIFU.i_bht.bht_upd_index_i};
            b10_pre_bht_upd_taken    = `PIFU.i_bht.bht_upd_taken_i;
            b10_pre_btb_upd_vd       = `PIFU.i_btb.btb_upd_vd_i;
            b10_pre_btb_upd_pc       = `PIFU.i_btb.btb_upd_pc_i;
            b10_pre_btb_upd_target   = `PIFU.i_btb.btb_upd_target_i;
            b10_pre_btb_upd_safe     = `PIFU.i_btb.btb_upd_safe_i;
            b10_pre_btb_upd_is_cond  = `PIFU.i_btb.btb_upd_is_cond_i;
            b10_pre_btb_upd_rvclo    = `PIFU.i_btb.btb_upd_rvclo_i;
            b10_pre_ibtb_upd_vd      = `PIFU.i_ibtb.ibtb_upd_vd_i;
            b10_pre_ibtb_upd_pc      = `PIFU.i_ibtb.ibtb_upd_pc_i;
            b10_pre_ibtb_upd_target  = `PIFU.i_ibtb.ibtb_upd_target_i;
            b10_pre_ras_flush        = `PIFU.i_ras.ras_flush_i;
            b10_pre_ras_push         = `PIFU.i_ras.ras_push_i;
            b10_pre_ras_pop          = `PIFU.i_ras.ras_pop_i;
            b10_pre_ras_data_i       = `PIFU.i_ras.ras_data_i;
            #1;
            $fwrite(b10_fd, "C %0d %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b\n",
                b10_cyc,
                {31'b0, (b10_pre_rst === 1'b1 && rst_n === 1'b1) ? 1'b1 : 1'b0},
                {{(32-SCR1_BP_BHT_IDX_W){1'b0}}, `PIFU.i_bht.bht_rindex_i},
                {{(32-SCR1_BP_BHT_IDX_W){1'b0}}, `PIFU.i_bht.bht_rindex2_i},
                {31'b0, b10_pre_bht_upd_vd},
                b10_pre_bht_upd_index,
                {31'b0, b10_pre_bht_upd_taken},
                `PIFU.i_btb.btb_query_pc_i,
                {31'b0, b10_pre_btb_upd_vd},
                b10_pre_btb_upd_pc,
                b10_pre_btb_upd_target,
                {31'b0, b10_pre_btb_upd_safe},
                {31'b0, b10_pre_btb_upd_is_cond},
                {31'b0, b10_pre_btb_upd_rvclo},
                `PIFU.i_ibtb.ibtb_query_pc_i,
                {31'b0, b10_pre_ibtb_upd_vd},
                b10_pre_ibtb_upd_pc,
                b10_pre_ibtb_upd_target,
                {31'b0, b10_pre_ras_flush},
                {31'b0, b10_pre_ras_push},
                {31'b0, b10_pre_ras_pop},
                b10_pre_ras_data_i,
                `PIFU.i_bpred.bp_instr_i,
                `PIFU.i_bpred.bp_pc_i,
                {31'b0, `PIFU.i_bpred.bp_vd_i},
                {31'b0, `PIFU.i_bpred.bp_bht_valid_i},
                {31'b0, `PIFU.i_bpred.bp_bht_taken_i},
                {31'b0, `PIFU.i_bht.bht_valid_o},
                {31'b0, `PIFU.i_bht.bht_taken_o},
                {31'b0, `PIFU.i_bht.bht_valid2_o},
                {31'b0, `PIFU.i_bht.bht_taken2_o},
                {31'b0, `PIFU.i_btb.btb_hit_o},
                `PIFU.i_btb.btb_target_o,
                {31'b0, `PIFU.i_btb.btb_safe_o},
                {31'b0, `PIFU.i_btb.btb_is_cond_o},
                {31'b0, `PIFU.i_btb.btb_rvclo_o},
                {{(32-SCR1_BP_BHT_IDX_W){1'b0}}, `PIFU.i_btb.btb_bht_index_o},
                {31'b0, `PIFU.i_ibtb.ibtb_hit_o},
                `PIFU.i_ibtb.ibtb_target_o,
                {31'b0, `PIFU.i_ras.ras_valid_o},
                `PIFU.i_ras.ras_data_o,
                {31'b0, `PIFU.i_bpred.bp_predict_taken_o},
                `PIFU.i_bpred.bp_predict_pc_o,
                {31'b0, `PIFU.i_bpred.bp_is_branch_o});
            b10_cyc = b10_cyc + 1;
        end
    end
end

final begin : b10_trace_tables
    if (b10_fd != 0) begin
        for (int i = 0; i < SCR1_BP_BHT_SIZE; i++)
            $fwrite(b10_fd, "T BHT %0d %b %b\n", i,
                {31'b0, `PIFU.i_bht.valid_q[i]}, {30'b0, `PIFU.i_bht.sat_q[i]});
        for (int i = 0; i < SCR1_BP_BTB_SIZE; i++)
            $fwrite(b10_fd, "T BTB %0d %b %b %b %b %b %b %b\n", i,
                {31'b0, `PIFU.i_btb.valid_q[i]},
                {{(SCR1_BP_BTB_IDX_W+2){1'b0}}, `PIFU.i_btb.tag_q[i]},
                `PIFU.i_btb.target_q[i],
                {31'b0, `PIFU.i_btb.safe_q[i]},
                {31'b0, `PIFU.i_btb.is_cond_q[i]},
                {31'b0, `PIFU.i_btb.rvclo_q[i]},
                {{(32-SCR1_BP_BHT_IDX_W){1'b0}}, `PIFU.i_btb.bht_index_q[i]});
        for (int i = 0; i < SCR1_BP_IBTB_SIZE; i++)
            $fwrite(b10_fd, "T IBTB %0d %b %b %b\n", i,
                {31'b0, `PIFU.i_ibtb.valid_q[i]},
                {{(SCR1_BP_IBTB_IDX_W+1){1'b0}}, `PIFU.i_ibtb.tag_q[i]},
                `PIFU.i_ibtb.target_q[i]);
        for (int i = 0; i < SCR1_RAS_DEPTH; i++)
            $fwrite(b10_fd, "T RAS %0d %b %b\n", i,
                {31'b0, `PIFU.i_ras.stack_q[i].valid}, `PIFU.i_ras.stack_q[i].ra);
        $fwrite(b10_fd, "E cycles=%0d\n", b10_cyc);
        $fclose(b10_fd);
        b10_fd = 0;
    end
end
`endif // TB_BP_CORE_SVA_FULL

initial begin
    bp_cfg cfg = new();
    cfg.bht_size  = SCR1_BP_BHT_SIZE;   cfg.bht_w  = SCR1_BP_BHT_IDX_W;
    cfg.btb_size  = SCR1_BP_BTB_SIZE;   cfg.btb_w  = SCR1_BP_BTB_IDX_W;
    cfg.ibtb_size = SCR1_BP_IBTB_SIZE;  cfg.ibtb_w = SCR1_BP_IBTB_IDX_W;
    cfg.ras_depth = SCR1_RAS_DEPTH;
    cfg.queue_depth = SCR1_IFU_QUEUE_SIZE_WORD;
    // Structure-enable flags for the RM-01 monitor (configuration-aware checks).
    cfg.en_bpred = 0; cfg.en_dynamic = 0; cfg.en_btb = 0; cfg.en_ras = 0;
    cfg.en_ibtb = 0; cfg.en_rviun = 0; cfg.en_rvclo = 0;
`ifdef SCR1_BPRED_EN
    cfg.en_bpred = 1;
`endif
`ifdef SCR1_BP_DYNAMIC
    cfg.en_dynamic = 1;
`endif
`ifdef SCR1_BP_BTB
    cfg.en_btb = 1;
`endif
`ifdef SCR1_BP_RAS_EN
    cfg.en_ras = 1;
`endif
`ifdef SCR1_BP_IBTB
    cfg.en_ibtb = 1;
`endif
`ifdef SCR1_BP_RVIUN
    cfg.en_rviun = 1;
`endif
`ifdef SCR1_BP_RVCLO
    cfg.en_rvclo = 1;
`endif
    uvm_config_db #(bp_cfg)::set(null, "*", "bp_cfg", cfg);
    uvm_config_db #(virtual pred_if)::set(null, "*", "pred_vif", pred_vif);
    uvm_config_db #(virtual rip_if)::set(null, "*", "rip_vif", rip_vif);
    uvm_config_db #(virtual prog_if)::set(null, "*", "prog_vif", prog_vif);
    run_test();
end

endmodule


