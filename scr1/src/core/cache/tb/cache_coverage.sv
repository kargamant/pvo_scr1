`timescale 1ns/1ps

module cache_coverage #(
    parameter bit ICACHE = 0
) (
    input logic                             clk,
    input cache_tb_pkg::cache_observation_t observed
);
    import cache_tb_pkg::*;
    localparam logic LAST_CMD = ICACHE ? RD : WR;

    // Basic bus activity only. Count transfers, not cycles spent waiting for ack.
    covergroup cache_bus_cg;
        option.per_instance = 1;
        cpu_command: coverpoint observed.cpu_request.cmd iff (observed.cpu_accepted) {
            bins commands[] = {[RD:LAST_CMD]};
        }
        memory_command: coverpoint observed.mem_request.cmd iff (observed.mem_accepted) {
            bins commands[] = {[RD:LAST_CMD]};
        }
        cpu_status: coverpoint observed.cpu_response.status {
            bins success = {RDY_OK};
            bins error = {RDY_ER};
        }
        memory_status: coverpoint observed.mem_response.status {
            bins success = {RDY_OK};
            bins error = {RDY_ER};
        }
    endgroup

    cache_bus_cg coverage = new();

    always @(negedge clk) begin
        if (observed.rst_n) coverage.sample();
    end
endmodule
