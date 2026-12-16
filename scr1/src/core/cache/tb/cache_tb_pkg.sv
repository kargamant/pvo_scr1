`timescale 1ns/1ps

package cache_tb_pkg;
    localparam int NUM_LINES  = 64;
    localparam int LINE_WORDS = 4;
    localparam logic [31:0] DDR_MASK = 32'hf800_0000;

    // Keep the reference address range independent of the DUT mask.
    localparam logic [31:0] DDR_START = 32'h0000_0000;
    localparam logic [31:0] DDR_END   = 32'h07ff_ffff;

    // SCR1 bus encodings. The RTL enum types live in $unit, outside this package.
    localparam logic RD = 1'b0;
    localparam logic WR = 1'b1;
    typedef logic [1:0] width_t;
    typedef logic [1:0] status_t;
    typedef logic [31:0] word_t;
    localparam width_t BYTE_ACCESS = 2'b00;
    localparam width_t HALF_ACCESS = 2'b01;
    localparam width_t WORD_ACCESS = 2'b10;
    localparam status_t NOTRDY = 2'b00;
    localparam status_t RDY_OK = 2'b01;
    localparam status_t RDY_ER = 2'b10;

    typedef struct packed {
        logic   req;
        logic   cmd;
        word_t  addr;
        width_t width;
        word_t  wdata;
    } cache_request_t;

    typedef struct packed {
        logic    ack;
        status_t status;
        word_t   rdata;
    } cache_response_t;

    typedef struct packed {
        int unsigned accept_wait;
        int unsigned response_delay;
        logic        error;
        word_t       upper_bits;
    } memory_plan_t;

    typedef struct packed {
        logic [NUM_LINES-1:0] valid;
        logic [7:0]           word_index;
        word_t                data;
        word_t                saved_data;
    } cache_probe_t;

    typedef struct packed {
        longint unsigned cycle;
        logic            rst_n;
        logic            invalidate;
        logic            invalidate_ack;
        cache_request_t  cpu_request;
        cache_response_t cpu_response;
        cache_request_t  mem_request;
        cache_response_t mem_response;
        logic            cpu_accepted;
        logic            mem_accepted;
        cache_probe_t    prior;
        cache_probe_t    updated;
    } cache_observation_t;

    typedef struct packed {
        cache_request_t request;
        status_t        status;
        word_t          data;
    } cache_result_t;

    // A CPU result becomes available independently of the DUT response cycle.
    typedef struct packed {
        cache_request_t memory;
        cache_result_t  cpu;
    } cache_prediction_t;

    function automatic logic is_cacheable(input word_t addr);
        return addr >= DDR_START && addr <= DDR_END;
    endfunction

    function automatic logic completed(input status_t status);
        return status == RDY_OK || status == RDY_ER;
    endfunction

    function automatic word_t width_mask(input width_t width);
        case (width)
            BYTE_ACCESS: return 32'h0000_00ff;
            HALF_ACCESS: return 32'h0000_ffff;
            WORD_ACCESS: return 32'hffff_ffff;
            default:     return 'x;
        endcase
    endfunction

    function automatic word_t load_data(input word_t data, input cache_request_t item);
        return (data >> (8 * item.addr[1:0])) & width_mask(item.width);
    endfunction

    function automatic word_t store_data(input word_t data, input cache_request_t item);
        int shift;
        word_t mask;
        shift = 8 * item.addr[1:0];
        mask = width_mask(item.width) << shift;
        return (data & ~mask) | ((item.wdata << shift) & mask);
    endfunction

    function automatic cache_request_t make_request(
        input logic cmd, input word_t addr,
        input width_t width = WORD_ACCESS, input word_t wdata = '0
    );
        return '{req: 1'b1, cmd: cmd, addr: addr, width: width, wdata: wdata};
    endfunction
endpackage
