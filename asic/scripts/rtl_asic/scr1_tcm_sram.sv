// ASIC variant of scr1_tcm: 4 x MEM2_4096X32 SRAM macros (64 KiB total).
//
// Replaces both scr1_tcm.sv and scr1_dp_memory.sv in the synthesis file list.
// Same port list and the same external timing contract as the behavioural
// version, with one deliberate exception: a byte/half-word store needs
// read-modify-write (the macro has a single write enable, no byte masks), so
// dmem_req_ack is held low for one extra cycle for partial stores. The core
// memory interface is handshake based, so this is legal; word stores and all
// reads keep the original one-cycle latency.
//
// ASSUMPTION (not verifiable without a GRLIB simulation model on this host):
//   CE and WE are active high, data is written on the rising edge of CK, Q is
//   the registered read data. This follows the GRLIB MEM1/MEM2 convention.
//   If the real macro differs, only the *_ce / *_we drivers below change.
//
// Address map inside the 64 KiB window:
//   word address [13:12] - bank select
//   word address [11:0]  - address inside MEM2_4096X32
`timescale 1ns/1ps

`include "scr1_memif.svh"
`include "scr1_arch_description.svh"

`ifdef SCR1_TCM_EN

module scr1_tcm #(
    parameter SCR1_TCM_SIZE = `SCR1_IMEM_AWIDTH'h00010000
) (
    input   logic                           clk,
    input   logic                           rst_n,

    output  logic                           imem_req_ack,
    input   logic                           imem_req,
    input   logic [`SCR1_IMEM_AWIDTH-1:0]   imem_addr,
    output  logic [`SCR1_IMEM_DWIDTH-1:0]   imem_rdata,
    output  type_scr1_mem_resp_e            imem_resp,

    output  logic                           dmem_req_ack,
    input   logic                           dmem_req,
    input   type_scr1_mem_cmd_e             dmem_cmd,
    input   type_scr1_mem_width_e           dmem_width,
    input   logic [`SCR1_DMEM_AWIDTH-1:0]   dmem_addr,
    input   logic [`SCR1_DMEM_DWIDTH-1:0]   dmem_wdata,
    output  logic [`SCR1_DMEM_DWIDTH-1:0]   dmem_rdata,
    output  type_scr1_mem_resp_e            dmem_resp
);

    localparam int unsigned BANK_WORDS = 4096;                     // 4096 x 32 = 16 KiB
    localparam int unsigned NUM_BANKS  = 4;
    localparam int unsigned BAW        = 12;                       // in-bank word addr
    localparam int unsigned SELW       = 2;                        // bank select
    localparam int unsigned AWORD      = 14;                       // 16384 words

    initial begin
        if (SCR1_TCM_SIZE != NUM_BANKS * BANK_WORDS * 4) begin
            $error("scr1_tcm_sram: SCR1_TCM_SIZE=%0d, only %0d bytes supported",
                   SCR1_TCM_SIZE, NUM_BANKS * BANK_WORDS * 4);
        end
    end

    //-----------------------------------------------------------------------
    // Core interface decode
    //-----------------------------------------------------------------------
    logic                   imem_rd;
    logic                   dmem_rd;
    logic                   dmem_wr;
    logic [3:0]             dmem_byteen;
    logic [31:0]            dmem_writedata;
    logic [31:0]            dmem_rdata_local;
    logic [1:0]             dmem_rdata_shift_reg;

    typedef enum logic [0:0] {TCM_IDLE, TCM_RMW_WR} type_tcm_state_e;
    type_tcm_state_e        state_q;

    logic [SELW-1:0]        sel_a_q;       // registered bank select, port A
    logic [SELW-1:0]        sel_b_q;       // registered bank select, port B

    assign imem_rd = imem_req;
    assign dmem_rd = dmem_req & (dmem_cmd == SCR1_MEM_CMD_RD);
    assign dmem_wr = dmem_req & (dmem_cmd == SCR1_MEM_CMD_WR);

    always_comb begin
        dmem_writedata = dmem_wdata;
        dmem_byteen    = 4'b1111;
        case (dmem_width)
            SCR1_MEM_WIDTH_BYTE : begin
                dmem_writedata = {(`SCR1_DMEM_DWIDTH /  8){dmem_wdata[7:0]}};
                dmem_byteen    = 4'b0001 << dmem_addr[1:0];
            end
            SCR1_MEM_WIDTH_HWORD : begin
                dmem_writedata = {(`SCR1_DMEM_DWIDTH / 16){dmem_wdata[15:0]}};
                dmem_byteen    = 4'b0011 << {dmem_addr[1], 1'b0};
            end
            default : begin
            end
        endcase
    end

    wire [31:0] byteen_mask = {{8{dmem_byteen[3]}}, {8{dmem_byteen[2]}},
                               {8{dmem_byteen[1]}}, {8{dmem_byteen[0]}}};

    // A partial store needs the old word first: hold the ack for one cycle.
    wire partial_store  = dmem_wr & (dmem_byteen != 4'b1111);
    wire partial_req    = dmem_req & partial_store;
    wire rmw_phase      = (state_q == TCM_RMW_WR);

    assign dmem_req_ack = rmw_phase ? 1'b1 : ~partial_req;
    assign imem_req_ack = 1'b1;

    //-----------------------------------------------------------------------
    // Address split
    //-----------------------------------------------------------------------
    wire [AWORD-1:0] imem_word = imem_addr[AWORD+1:2];
    wire [AWORD-1:0] dmem_word = dmem_addr[AWORD+1:2];

    wire [BAW-1:0]   imem_bank_addr = imem_word[BAW-1:0];
    wire [BAW-1:0]   dmem_bank_addr = dmem_word[BAW-1:0];
    wire [SELW-1:0]  imem_bank_sel  = imem_word[AWORD-1:BAW];
    wire [SELW-1:0]  dmem_bank_sel  = dmem_word[AWORD-1:BAW];

    //-----------------------------------------------------------------------
    // Macro port control
    //   port A: instruction fetch, read only
    //   port B: data, 1RW; in the RMW first cycle it reads, in the second it
    //           writes the merged word
    //-----------------------------------------------------------------------
    wire        a_ce   = imem_rd;
    wire [31:0] a_q [NUM_BANKS];
    wire [31:0] b_q [NUM_BANKS];

    wire        b_read_now  = (state_q == TCM_IDLE) & ~partial_req & dmem_rd;
    wire        b_rmw_read  = (state_q == TCM_IDLE) &  partial_req;
    wire        b_write_now = ((state_q == TCM_IDLE) & ~partial_req & dmem_wr) | rmw_phase;
    wire        b_ce        = b_read_now | b_rmw_read | b_write_now;
    wire [31:0] b_d         = rmw_phase
                            ? ((b_q[sel_b_q] & ~byteen_mask) |
                               (dmem_writedata & byteen_mask))
                            : dmem_writedata;

    //-----------------------------------------------------------------------
    // Bank instances
    //-----------------------------------------------------------------------
    genvar bank;
    generate
        for (bank = 0; bank < NUM_BANKS; bank++) begin : g_bank
            MEM2_4096X32 u_mem (
                .CK1  (clk),
                .CE1  (a_ce & (imem_bank_sel == bank)),
                .WE1  (1'b0),
                .A1   (imem_bank_addr),
                .D1   (32'h0),
                .Q1   (a_q[bank]),

                .CK2  (clk),
                .CE2  (b_ce & (dmem_bank_sel == bank)),
                .WE2  (b_write_now & (dmem_bank_sel == bank)),
                .A2   (dmem_bank_addr),
                .D2   (b_d),
                .Q2   (b_q[bank])
            );
        end
    endgenerate

    //-----------------------------------------------------------------------
    // Read data muxes (bank select registered one cycle before the data)
    //-----------------------------------------------------------------------
    always_ff @(posedge clk, negedge rst_n) begin
        if (~rst_n) begin
            sel_a_q <= '0;
            sel_b_q <= '0;
        end else begin
            if (a_ce) sel_a_q <= imem_bank_sel;
            if (b_ce) sel_b_q <= dmem_bank_sel;
        end
    end

    assign imem_rdata       = a_q[sel_a_q];
    assign dmem_rdata_local = b_q[sel_b_q];

    //-----------------------------------------------------------------------
    // Response generation: resp is raised in the cycle after the request was
    // accepted and held until the request drops (same contract as SDK).
    //-----------------------------------------------------------------------
    wire imem_acc = imem_req;
    wire dmem_acc = dmem_req & dmem_req_ack;

    always_ff @(posedge clk, negedge rst_n) begin
        if (~rst_n) begin
            imem_resp <= SCR1_MEM_RESP_NOTRDY;
        end else if (imem_acc) begin
            imem_resp <= SCR1_MEM_RESP_RDY_OK;
        end else if (~imem_req) begin
            imem_resp <= SCR1_MEM_RESP_NOTRDY;
        end
    end

    always_ff @(posedge clk, negedge rst_n) begin
        if (~rst_n) begin
            dmem_resp <= SCR1_MEM_RESP_NOTRDY;
        end else if (dmem_acc) begin
            dmem_resp <= SCR1_MEM_RESP_RDY_OK;
        end else if (~dmem_req) begin
            dmem_resp <= SCR1_MEM_RESP_NOTRDY;
        end
    end

    //-----------------------------------------------------------------------
    // RMW state
    //-----------------------------------------------------------------------
    always_ff @(posedge clk, negedge rst_n) begin
        if (~rst_n) begin
            state_q <= TCM_IDLE;
        end else if (rmw_phase) begin
            state_q <= TCM_IDLE;
        end else if (partial_req) begin
            state_q <= TCM_RMW_WR;
        end
    end

    //-----------------------------------------------------------------------
    // Data output alignment (byte/half reads)
    //-----------------------------------------------------------------------
    always_ff @(posedge clk) begin
        if (dmem_rd) begin
            dmem_rdata_shift_reg <= dmem_addr[1:0];
        end
    end

    assign dmem_rdata = dmem_rdata_local >> (8 * dmem_rdata_shift_reg);

endmodule : scr1_tcm

`endif // SCR1_TCM_EN
