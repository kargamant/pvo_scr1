`timescale 1ns/1ps

module cache_scoreboard (
    input logic                             clk,
    input cache_tb_pkg::cache_prediction_t  expected,
    input cache_tb_pkg::cache_observation_t observed
);
    import cache_tb_pkg::*;

    cache_result_t results[$];
    int unsigned memory_transfers = 0;
    int unsigned cpu_responses = 0;
    int unsigned errors = 0;

    task automatic compare_transfer(input cache_request_t wanted, input cache_request_t actual);
        word_t mask;
        mask = (wanted.cmd == WR) ? width_mask(wanted.width) : '0;
        if (!wanted.req || actual.cmd !== wanted.cmd || actual.addr !== wanted.addr ||
            actual.width !== wanted.width || (actual.wdata & mask) !== (wanted.wdata & mask)) begin
            errors++;
            $error("%m cycle %0d: memory request expected req/cmd/addr/width/data %b/%b/%h/%b/%h, got %b/%b/%h/%b/%h",
                   observed.cycle, wanted.req, wanted.cmd, wanted.addr, wanted.width, wanted.wdata,
                   actual.req, actual.cmd, actual.addr, actual.width, actual.wdata);
        end
    endtask

    task automatic compare_result(input cache_result_t wanted, input cache_response_t actual);
        word_t mask;
        mask = '0;
        if (wanted.status == RDY_OK && wanted.request.cmd == RD)
            mask = width_mask(wanted.request.width);
        if (actual.status !== wanted.status || (actual.rdata & mask) !== (wanted.data & mask)) begin
            errors++;
            $error("%m cycle %0d: CPU addr=%h expected status/data %b/%h, got %b/%h (mask=%h)",
                   observed.cycle, wanted.request.addr, wanted.status, wanted.data,
                   actual.status, actual.rdata, mask);
        end
    endtask

    // Pair transactions in order. A prediction may precede the CPU reply.
    always @(negedge clk) begin
        cache_result_t result;
        if (!observed.rst_n) begin
            results.delete();
        end else begin
            if (observed.mem_accepted) begin
                memory_transfers++;
                compare_transfer(expected.memory, observed.mem_request);
            end
            if (completed(expected.cpu.status)) results.push_back(expected.cpu);
            if (completed(observed.cpu_response.status)) begin
                cpu_responses++;
                if (results.size() == 0) begin
                    errors++;
                    $error("%m cycle %0d: unexpected CPU response %b",
                           observed.cycle, observed.cpu_response.status);
                end else begin
                    result = results.pop_front();
                    compare_result(result, observed.cpu_response);
                end
            end
        end
    end
endmodule
