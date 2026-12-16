`timescale 1ns/1ps

module cache_monitor (
    input  logic                             clk,
    input  logic                             rst_n,
    input  cache_tb_pkg::cache_request_t     cpu_request,
    input  cache_tb_pkg::cache_response_t    cpu_response,
    input  cache_tb_pkg::cache_request_t     mem_request,
    input  cache_tb_pkg::cache_response_t    mem_response,
    input  logic                             invalidate,
    input  logic                             invalidate_ack,
    input  cache_tb_pkg::cache_probe_t       probe,
    output cache_tb_pkg::cache_observation_t observed
);
    import cache_tb_pkg::*;

    longint unsigned cycle = 0;
    always @(posedge clk) begin
        cache_observation_t sample;
        cycle = cycle + 1;
        sample.cycle          = cycle;
        sample.rst_n          = rst_n;
        sample.cpu_request    = cpu_request;
        sample.cpu_response   = cpu_response;
        sample.mem_request    = mem_request;
        sample.mem_response   = mem_response;
        sample.cpu_accepted   = rst_n && cpu_request.req && cpu_response.ack;
        sample.mem_accepted   = rst_n && mem_request.req && mem_response.ack;
        sample.invalidate     = invalidate;
        sample.invalidate_ack = invalidate_ack;
        sample.prior          = probe;

        // Only internal probes are sampled again after nonblocking assignments.
        #1ps;
        sample.updated = probe;
        observed = sample;
    end
endmodule
