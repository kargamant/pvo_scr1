`timescale 1ns/1ps
`include "scr1_memif.svh"

module cache_tb;
    bit clk;
    bit rst_n;

    always #5 clk = ~clk;

    cache_channel #(.ICACHE(1)) icache (.clk(clk), .rst_n(rst_n));
    cache_channel #(.ICACHE(0)) dcache (.clk(clk), .rst_n(rst_n));

    task automatic apply_reset(input int unsigned cycles = 2);
        if (cycles == 0) return;
        if (clk) @(negedge clk);
        rst_n = 0;
        repeat (cycles) @(negedge clk);
        rst_n = 1;
    endtask

    initial begin
        apply_reset();
    end
endmodule

// Each block owns its stimulus, memory, prediction and observation streams.
module cache_channel #(
    parameter bit ICACHE = 0
) (
    input logic clk,
    input logic rst_n
);
    import cache_tb_pkg::*;

    cache_request_t request, cpu_request, mem_request;
    cache_response_t cpu_response, mem_response;
    cache_observation_t observed;
    cache_prediction_t expected;
    cache_probe_t probe;
    logic invalidate_request, invalidate, invalidate_ack;
    logic [7:0] probe_index;
    wire cpu_accepted = cpu_request.req && cpu_response.ack;
    wire mem_accepted = mem_request.req && mem_response.ack;

    cache_generator #(.ICACHE(ICACHE)) generator (
        .clk            (clk),
        .rst_n          (rst_n),
        .cpu_response   (cpu_response),
        .invalidate_ack (invalidate_ack),
        .request        (request),
        .invalidate     (invalidate_request)
    );

    cache_driver driver (
        .rst_n        (rst_n),
        .request      (request),
        .invalidate   (invalidate_request),
        .cpu_request  (cpu_request),
        .invalidate_i (invalidate)
    );

    // Follow the word selected by the accepted CPU address across a miss.
    always @(posedge clk) begin
        if (!rst_n) probe_index <= '0;
        else if (cpu_accepted) probe_index <= cpu_request.addr[9:2];
    end
    assign probe.word_index = probe_index;

    generate
        if (ICACHE) begin : instruction
            scr1_icache #(
                .CACHEABLE_ADDR_MASK    (DDR_MASK),
                .CACHEABLE_ADDR_PATTERN ('0),
                .NUM_LINES              (NUM_LINES),
                .LINE_WORDS             (LINE_WORDS)
            ) dut (
                .clk              (clk),
                .rst_n            (rst_n),
                .invalidate_i     (invalidate),
                .invalidate_ack_o (invalidate_ack),
                .cpu_req_i        (cpu_request.req),
                .cpu_cmd_i        (type_scr1_mem_cmd_e'(cpu_request.cmd)),
                .cpu_addr_i       (cpu_request.addr),
                .cpu_req_ack_o    (cpu_response.ack),
                .cpu_resp_o       (cpu_response.status),
                .cpu_rdata_o      (cpu_response.rdata),
                .mem_req_o        (mem_request.req),
                .mem_cmd_o        (mem_request.cmd),
                .mem_addr_o       (mem_request.addr),
                .mem_req_ack_i    (mem_response.ack),
                .mem_resp_i       (type_scr1_mem_resp_e'(mem_response.status)),
                .mem_rdata_i      (mem_response.rdata)
            );
            assign mem_request.width = WORD_ACCESS;
            assign mem_request.wdata = '0;
            assign probe.valid      = dut.valid_q;
            assign probe.data       = dut.data_mem[probe_index];
            assign probe.saved_data = dut.response_data_q;
        end else begin : data
            scr1_dcache #(
                .CACHEABLE_ADDR_MASK    (DDR_MASK),
                .CACHEABLE_ADDR_PATTERN ('0),
                .NUM_LINES              (NUM_LINES),
                .LINE_WORDS             (LINE_WORDS)
            ) dut (
                .clk           (clk),
                .rst_n         (rst_n),
                .flush_i       (1'b0),
                .flush_ack_o   (),
                .cpu_req_i     (cpu_request.req),
                .cpu_cmd_i     (type_scr1_mem_cmd_e'(cpu_request.cmd)),
                .cpu_addr_i    (cpu_request.addr),
                .cpu_width_i   (type_scr1_mem_width_e'(cpu_request.width)),
                .cpu_wdata_i   (cpu_request.wdata),
                .cpu_req_ack_o (cpu_response.ack),
                .cpu_resp_o    (cpu_response.status),
                .cpu_rdata_o   (cpu_response.rdata),
                .mem_req_o     (mem_request.req),
                .mem_cmd_o     (mem_request.cmd),
                .mem_addr_o    (mem_request.addr),
                .mem_width_o   (mem_request.width),
                .mem_wdata_o   (mem_request.wdata),
                .mem_req_ack_i (mem_response.ack),
                .mem_resp_i    (type_scr1_mem_resp_e'(mem_response.status)),
                .mem_rdata_i   (mem_response.rdata)
            );
            assign invalidate_ack   = 1'b0;
            assign probe.valid      = dut.valid_q;
            assign probe.data       = dut.data_mem[probe_index];
            assign probe.saved_data = dut.response_data_q;
        end
    endgenerate

    cache_memory memory (
        .clk      (clk),
        .rst_n    (rst_n),
        .request  (mem_request),
        .response (mem_response)
    );

    cache_reference_model #(.ICACHE(ICACHE)) reference_model (
        .clk          (clk),
        .rst_n        (rst_n),
        .request      (request),
        .cpu_accepted (cpu_accepted),
        .invalidate   (invalidate),
        .mem_accepted (mem_accepted),
        .mem_response (mem_response),
        .expected     (expected)
    );

    cache_monitor monitor (
        .clk            (clk),
        .rst_n          (rst_n),
        .cpu_request    (cpu_request),
        .cpu_response   (cpu_response),
        .mem_request    (mem_request),
        .mem_response   (mem_response),
        .invalidate     (invalidate),
        .invalidate_ack (invalidate_ack),
        .probe          (probe),
        .observed       (observed)
    );

    cache_scoreboard scoreboard (
        .clk      (clk),
        .expected (expected),
        .observed (observed)
    );

    cache_coverage #(.ICACHE(ICACHE)) coverage_collector (
        .clk      (clk),
        .observed (observed)
    );
endmodule
