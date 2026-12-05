// Behavioural model of MEM2_4096X32, used only for simulation of the ASIC
// TCM overlay (never in the synthesis file list).
//
// Convention assumed for the real macro (see scr1_tcm_sram.sv): CE and WE are
// active high, write takes effect on the rising CK edge, Q is the registered
// read data updated when CE=1 and WE=0.
`timescale 1ns/1ps

module MEM2_4096X32 (
    input  logic        CK1,
    input  logic        CE1,
    input  logic        WE1,
    input  logic [11:0] A1,
    input  logic [31:0] D1,
    output logic [31:0] Q1,

    input  logic        CK2,
    input  logic        CE2,
    input  logic        WE2,
    input  logic [11:0] A2,
    input  logic [31:0] D2,
    output logic [31:0] Q2
);

    logic [31:0] mem [0:4095];

    always_ff @(posedge CK1) begin
        if (CE1) begin
            if (WE1) begin
                mem[A1] <= D1;
            end else begin
                Q1 <= mem[A1];
            end
        end
    end

    always_ff @(posedge CK2) begin
        if (CE2) begin
            if (WE2) begin
                mem[A2] <= D2;
            end else begin
                Q2 <= mem[A2];
            end
        end
    end

endmodule
