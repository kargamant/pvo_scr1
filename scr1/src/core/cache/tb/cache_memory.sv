`timescale 1ns/1ps

module cache_memory (
    input  logic                          clk,
    input  logic                          rst_n,
    input  cache_tb_pkg::cache_request_t  request,
    output cache_tb_pkg::cache_response_t response
);
    import cache_tb_pkg::*;

    // Sparse backing store, indexed by the full word address (DDR and bypass).
    word_t words [bit [29:0]];
    memory_plan_t plans[$];
    memory_plan_t active_plan;
    cache_request_t pending;
    int unsigned waited, remaining;

    function automatic word_t peek_word(input word_t addr);
        if (words.exists(addr[31:2])) return words[addr[31:2]];
        return {addr[31:2], 2'b00} ^ 32'ha53c_962d;
    endfunction

    task automatic poke_word(input word_t addr, input word_t data);
        words[addr[31:2]] = data;
    endtask

    // Queue one plan per accepted transfer. Delays count rising edges.
    task automatic plan_response(
        input int unsigned accept_wait = 0,
        input int unsigned response_delay = 1,
        input bit error = 0,
        input word_t upper_bits = '0
    );
        memory_plan_t plan;
        if (response_delay == 0) $fatal(1, "%m: response_delay must be positive");
        plan.accept_wait    = accept_wait;
        plan.response_delay = response_delay;
        plan.error          = error;
        plan.upper_bits     = upper_bits;
        plans.push_back(plan);
    endtask

    // Sample on the same edge as the DUT. Reset cancels transfers, not memory contents.
    always @(posedge clk) begin
        if (!rst_n) begin
            plans.delete();
            pending = '0;
            waited = 0;
            remaining = 0;
        end else begin
            if (pending.req) begin
                if (completed(response.status)) begin
                    if (response.status == RDY_OK && pending.cmd == WR)
                        poke_word(pending.addr, store_data(peek_word(pending.addr), pending));
                    pending = '0;
                end else begin
                    remaining = remaining - 1;
                end
            end

            if (request.req && response.ack) begin
                pending = request;
                if (plans.size() != 0) active_plan = plans.pop_front();
                else begin
                    active_plan = '0;
                    active_plan.response_delay = 1;
                end
                remaining = active_plan.response_delay;
                waited = 0;
            end else if (!pending.req && request.req) begin
                waited = waited + 1;
            end else begin
                waited = 0;
            end
        end
    end

    // Allow testbench tasks at the falling edge to set the next plan or memory data.
    always @(negedge clk) begin
        memory_plan_t head;
        #1ps;
        response = '0;
        if (rst_n) begin
            if (pending.req && remaining == 1) begin
                response.status = active_plan.error ? RDY_ER : RDY_OK;
                if (!active_plan.error && pending.cmd == RD)
                    response.rdata = load_data(peek_word(pending.addr), pending)
                                   | (active_plan.upper_bits & ~width_mask(pending.width));
            end
            if (!pending.req || remaining == 1) begin
                head = '0;
                if (plans.size() != 0) head = plans[0];
                response.ack = waited >= head.accept_wait;
            end
        end
    end
endmodule
