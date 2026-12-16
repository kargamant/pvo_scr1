`timescale 1ns/1ps

module cache_driver (
    input  logic                         rst_n,
    input  cache_tb_pkg::cache_request_t request,
    input  logic                         invalidate,
    output cache_tb_pkg::cache_request_t cpu_request,
    output logic                         invalidate_i
);
    assign cpu_request  = rst_n ? request : '0;
    assign invalidate_i = rst_n && invalidate;
endmodule
