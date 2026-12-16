`timescale 1ns/1ps

module cache_reference_model #(
    parameter bit ICACHE = 0
) (
    input  logic                            clk,
    input  logic                            rst_n,
    input  cache_tb_pkg::cache_request_t    request,
    input  logic                            cpu_accepted,
    input  logic                            invalidate,
    input  logic                            mem_accepted,
    input  cache_tb_pkg::cache_response_t   mem_response,
    output cache_tb_pkg::cache_prediction_t expected
);
    import cache_tb_pkg::*;

    // Logical cache lines, independent of the DUT RAM layout and state machine.
    bit [NUM_LINES-1:0] valid;
    logic [21:0] tags [0:NUM_LINES-1];
    word_t lines [0:NUM_LINES-1][0:LINE_WORDS-1];

    cache_request_t current;
    bit filling, write_hit, waiting_for_memory, invalidate_pending;
    int unsigned returned_words;
    cache_prediction_t prediction;
    cache_result_t local_result;

    function automatic logic [1:0] refill_index();
        if (ICACHE) return (current.addr[3:2] + returned_words) % LINE_WORDS;
        return returned_words[1:0];
    endfunction

    function automatic cache_request_t next_transfer();
        word_t addr;
        if (!filling) return current;
        addr = {current.addr[31:4], refill_index(), 2'b00};
        return make_request(RD, addr);
    endfunction

    function automatic cache_result_t result_for(input status_t status, input word_t data = '0);
        return '{request: current, status: status, data: data};
    endfunction

    task automatic accept_cpu_request();
        logic [5:0] index;
        bit hit;
        current = request;
        index = request.addr[9:4];
        hit = valid[index] && (tags[index] == request.addr[31:10]);
        returned_words = 0;
        filling = 0;
        write_hit = 0;

        if (request.addr <= 32'h07ff_ffff) begin
            if (request.cmd == WR) begin
                write_hit = hit;
            end else if (hit) begin
                local_result = result_for(RDY_OK, load_data(lines[index][request.addr[3:2]], request));
                current.req = 0;
            end else begin
                filling = 1;
                valid[index] = 0;
            end
        end
    endtask

    task automatic consume_memory_response();
        logic [5:0] index;
        logic [1:0] offset;
        index = current.addr[9:4];
        offset = current.addr[3:2];
        waiting_for_memory = 0;

        if (mem_response.status == RDY_ER) begin
            // A background error cannot revoke a previously delivered instruction.
            if (!(ICACHE && filling && returned_words != 0))
                prediction.cpu = result_for(RDY_ER);
            current.req = 0;
            filling = 0;
        end else if (filling) begin
            lines[index][refill_index()] = mem_response.rdata;
            returned_words = returned_words + 1;
            if (ICACHE && returned_words == 1)
                prediction.cpu = result_for(RDY_OK, mem_response.rdata);
            if (returned_words == LINE_WORDS) begin
                tags[index] = current.addr[31:10];
                valid[index] = 1;
                if (!ICACHE)
                    prediction.cpu = result_for(RDY_OK, load_data(lines[index][offset], current));
                current.req = 0;
                filling = 0;
            end
        end else begin
            if (write_hit) local_result = result_for(RDY_OK);
            else prediction.cpu = result_for(RDY_OK, mem_response.rdata);
            current.req = 0;
        end
    endtask

    // A read hit becomes eligible one cycle after acceptance, a write hit one
    // cycle after DMEM success. This also preserves a previous reply when a
    // new read hits on the same edge.
    task automatic retire_hit();
        logic [5:0] index;
        logic [1:0] offset;
        index = local_result.request.addr[9:4];
        offset = local_result.request.addr[3:2];
        if (local_result.request.cmd == WR)
            lines[index][offset] = store_data(lines[index][offset], local_result.request);
        prediction.cpu = local_result;
        local_result = '0;
    endtask

    // The model sees accepted CPU inputs and memory replies, never DUT cache state.
    always @(posedge clk) begin
        prediction = '0;
        if (!rst_n) begin
            valid = '0;
            current = '0;
            local_result = '0;
            filling = 0;
            write_hit = 0;
            waiting_for_memory = 0;
            invalidate_pending = 0;
            returned_words = 0;
        end else begin
            if (local_result.request.req) retire_hit();
            if (invalidate) invalidate_pending = 1;
            if (waiting_for_memory && completed(mem_response.status))
                consume_memory_response();

            if (invalidate_pending && !waiting_for_memory && (!filling || returned_words != 0)) begin
                valid = '0;
                current.req = 0;
                filling = 0;
                invalidate_pending = 0;
            end
            if (cpu_accepted && !invalidate)
                accept_cpu_request();

            // Bypass may present a memory request on the CPU acceptance edge.
            if (current.req && !waiting_for_memory) begin
                prediction.memory = next_transfer();
                if (mem_accepted) waiting_for_memory = 1;
            end
        end
        expected <= prediction;
    end
endmodule
