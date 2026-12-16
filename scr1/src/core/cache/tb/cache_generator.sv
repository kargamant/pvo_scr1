`timescale 1ns/1ps

module cache_generator #(
    parameter bit ICACHE = 0,
    parameter int unsigned TIMEOUT_CYCLES = 1000
) (
    input  logic                          clk,
    input  logic                          rst_n,
    input  cache_tb_pkg::cache_response_t cpu_response,
    input  logic                          invalidate_ack,
    output cache_tb_pkg::cache_request_t  request,
    output logic                          invalidate
);
    import cache_tb_pkg::*;

    initial begin
        request = '0;
        invalidate = 0;
    end

    // Change pins in the low phase. Consecutive calls may share a falling edge.
    task automatic drive_request(input cache_request_t item);
        if (clk) @(negedge clk);
        if (!rst_n && item.req) wait (rst_n);
        if (item.req) begin
            if (ICACHE && (item.cmd != RD || item.width != WORD_ACCESS))
                $fatal(1, "%m: I-cache accepts word reads only");
            case (item.width)
                BYTE_ACCESS: ;
                HALF_ACCESS: if (item.addr[0]) $fatal(1, "%m: unaligned halfword");
                WORD_ACCESS: if (item.addr[1:0] != 0) $fatal(1, "%m: unaligned word");
                default: $fatal(1, "%m: invalid access width");
            endcase
        end
        request = item;
    endtask

    task automatic idle_cycles(input int unsigned count = 1);
        drive_request('0);
        repeat (count) @(negedge clk);
    endtask

    // Low-level drive_request can also replace or withdraw an unaccepted item.
    task automatic send(input cache_request_t item, output bit accepted);
        accepted = 0;
        if (!item.req) $fatal(1, "%m: send requires an active request");
        drive_request(item);
        repeat (TIMEOUT_CYCLES) begin
            @(posedge clk);
            if (!rst_n || cpu_response.ack) begin
                accepted = rst_n && cpu_response.ack;
                @(negedge clk);
                request = '0;
                return;
            end
        end
        $fatal(1, "%m: timeout waiting for acceptance, addr=%h", item.addr);
    endtask

    task automatic wait_response(output cache_response_t result);
        result = '0;
        repeat (TIMEOUT_CYCLES) begin
            @(posedge clk);
            if (!rst_n || completed(cpu_response.status)) begin
                if (rst_n) result = cpu_response;
                @(negedge clk);
                return;
            end
        end
        $fatal(1, "%m: timeout waiting for CPU response");
    endtask

    // NOTRDY on return means that reset cancelled the transaction.
    task automatic transact(input cache_request_t item, output cache_response_t result);
        bit accepted;
        result = '0;
        send(item, accepted);
        if (accepted) wait_response(result);
    endtask

    task automatic read(input word_t addr, output cache_response_t result,
                        input width_t width = WORD_ACCESS);
        transact(make_request(RD, addr, width), result);
    endtask

    task automatic write(input word_t addr, input word_t data,
                         output cache_response_t result, input width_t width = WORD_ACCESS);
        transact(make_request(WR, addr, width, data), result);
    endtask

    // Independent of the request task so invalidation can overlap a refill.
    task automatic invalidate_cache();
        if (!ICACHE) $fatal(1, "%m: invalidation is only available on I-cache");
        wait (rst_n);
        if (clk) @(negedge clk);
        invalidate = 1;
        repeat (TIMEOUT_CYCLES) begin
            @(posedge clk);
            if (!rst_n || invalidate_ack) begin
                @(negedge clk);
                invalidate = 0;
                return;
            end
        end
        $fatal(1, "%m: timeout waiting for invalidate_ack_o");
    endtask

    always @(negedge rst_n) begin
        request = '0;
        invalidate = 0;
    end
endmodule
