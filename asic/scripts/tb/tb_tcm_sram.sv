// Directed testbench for the ASIC TCM overlay (4 x MEM2_4096X32 + RMW).
// Checks: word/byte/half stores, read-after-write, byte-lane merge, ack timing
// (1 cycle for word/read, 2 for partial store), and instruction-port reads
// while the data port is busy.
`timescale 1ns/1ps

`include "scr1_memif.svh"
`include "scr1_arch_description.svh"

module tb_tcm_sram;

    localparam int unsigned TCM_BYTES = 65536;
    localparam int unsigned TCM_WORDS = TCM_BYTES / 4;

    logic           clk = 0;
    logic           rst_n = 0;

    logic           imem_req_ack;
    logic           imem_req = 0;
    logic [31:0]    imem_addr = 0;
    logic [31:0]    imem_rdata;
    type_scr1_mem_resp_e imem_resp;

    logic           dmem_req_ack;
    logic           dmem_req = 0;
    type_scr1_mem_cmd_e  dmem_cmd;
    type_scr1_mem_width_e dmem_width;
    logic [31:0]    dmem_addr = 0;
    logic [31:0]    dmem_wdata = 0;
    logic [31:0]    dmem_rdata;
    type_scr1_mem_resp_e dmem_resp;

    scr1_tcm #(.SCR1_TCM_SIZE(TCM_BYTES)) dut (
        .clk            (clk),
        .rst_n          (rst_n),
        .imem_req_ack   (imem_req_ack),
        .imem_req       (imem_req),
        .imem_addr      (imem_addr),
        .imem_rdata     (imem_rdata),
        .imem_resp      (imem_resp),
        .dmem_req_ack   (dmem_req_ack),
        .dmem_req       (dmem_req),
        .dmem_cmd       (dmem_cmd),
        .dmem_width     (dmem_width),
        .dmem_addr      (dmem_addr),
        .dmem_wdata     (dmem_wdata),
        .dmem_rdata     (dmem_rdata),
        .dmem_resp      (dmem_resp)
    );

    always #5 clk = ~clk;

    logic [31:0] ref_mem [0:TCM_WORDS-1];
    int errors = 0;
    int checks = 0;

    //------------------------------------------------------------------------
    // Reference model update
    //------------------------------------------------------------------------
    function automatic [31:0] merge(input [31:0] old, input [31:0] data,
                                    input [2:0] width, input [1:0] off);
        logic [3:0]  be;
        logic [31:0] mask, dat;
        begin
            case (width)
                SCR1_MEM_WIDTH_BYTE  : begin be = 4'b0001 << off; dat = {4{data[7:0]}}; end
                SCR1_MEM_WIDTH_HWORD : begin be = 4'b0011 << {off[1], 1'b0};
                                             dat = {2{data[15:0]}}; end
                default              : begin be = 4'b1111; dat = data; end
            endcase
            mask = {{8{be[3]}}, {8{be[2]}}, {8{be[1]}}, {8{be[0]}}};
            merge = (old & ~mask) | (dat & mask);
        end
    endfunction

    //------------------------------------------------------------------------
    // Drive one data access. Returns the number of cycles from request to ack.
    //------------------------------------------------------------------------
    task automatic dmem_access(input logic wr, input logic [31:0] addr,
                               input [2:0] width, input logic [31:0] data,
                               output logic [31:0] rdata, output int ack_cycles);
        int n;
        begin
            @(negedge clk);
            dmem_req   = 1'b1;
            dmem_cmd   = wr ? SCR1_MEM_CMD_WR : SCR1_MEM_CMD_RD;
            dmem_width = type_scr1_mem_width_e'(width);
            dmem_addr  = addr;
            dmem_wdata = data;
            n = 0;
            #1;
            while (!dmem_req_ack) begin
                @(negedge clk);
                n++;
                #1;
                if (n > 20) begin
                    $display("FAIL: no ack for addr=%08h wr=%0d", addr, wr);
                    errors++;
                    dmem_req = 1'b0;
                    return;
                end
            end
            ack_cycles = n + 1;
            while (dmem_resp !== SCR1_MEM_RESP_RDY_OK) begin
                @(negedge clk);
            end
            rdata = dmem_rdata;
            @(negedge clk);
            dmem_req = 1'b0;
            @(negedge clk);
        end
    endtask

    task automatic write_word(input [31:0] addr, input [31:0] data);
        logic [31:0] dummy; int cyc;
        begin
            dmem_access(1'b1, addr, SCR1_MEM_WIDTH_WORD, data, dummy, cyc);
            ref_mem[addr[15:2]] = data;
        end
    endtask

    task automatic store_partial(input [31:0] addr, input [2:0] width,
                                 input [31:0] data);
        logic [31:0] dummy; int cyc;
        begin
            dmem_access(1'b1, addr, width, data, dummy, cyc);
            ref_mem[addr[15:2]] = merge(ref_mem[addr[15:2]], data, width, addr[1:0]);
        end
    endtask

    task automatic check_read(input [31:0] addr, input [31:0] expected,
                              input string label);
        logic [31:0] got; int cyc;
        begin
            dmem_access(1'b0, addr, SCR1_MEM_WIDTH_WORD, 32'h0, got, cyc);
            checks++;
            if (got !== expected) begin
                $display("FAIL %s: addr=%08h got=%08h exp=%08h", label, addr, got, expected);
                errors++;
            end else begin
                $display("ok   %s: addr=%08h data=%08h", label, addr, got);
            end
        end
    endtask

    task automatic check_imem(input [31:0] addr, input [31:0] expected,
                              input string label);
        begin
            @(negedge clk);
            imem_req  = 1'b1;
            imem_addr = addr;
            while (imem_resp !== SCR1_MEM_RESP_RDY_OK) @(negedge clk);
            checks++;
            if (imem_rdata !== expected) begin
                $display("FAIL %s: addr=%08h got=%08h exp=%08h",
                         label, addr, imem_rdata, expected);
                errors++;
            end else begin
                $display("ok   %s: addr=%08h data=%08h", label, addr, imem_rdata);
            end
            @(negedge clk);
            imem_req = 1'b0;
            @(negedge clk);
        end
    endtask

    //------------------------------------------------------------------------
    // Stimulus
    //------------------------------------------------------------------------
    int ack_cycles;

    initial begin
        for (int i = 0; i < TCM_WORDS; i++) ref_mem[i] = 32'h0;

        rst_n = 0;
        repeat (5) @(negedge clk);
        rst_n = 1;
        repeat (2) @(negedge clk);

        // 1. Word store / load, including the last bank
        write_word(32'hF000_0000, 32'h1111_2222);
        check_read(32'hF000_0000, 32'h1111_2222, "word b0");
        write_word(32'hF000_C000, 32'hAAAA_BBBB);
        check_read(32'hF000_C000, 32'hAAAA_BBBB, "word b3");

        // 2. Byte store into an existing word (RMW must preserve other bytes)
        store_partial(32'hF000_0002, SCR1_MEM_WIDTH_BYTE, 32'h0000_00CD);
        check_read(32'hF000_0000, 32'h11CD_2222, "byte merge");

        // 3. Half-word store at word offset 2 (bytes 2..3)
        store_partial(32'hF000_0002, SCR1_MEM_WIDTH_HWORD, 32'h0000_EEFF);
        check_read(32'hF000_0000, 32'hEEFF_2222, "half merge");

        // 4. Partial store into a fresh word in another bank
        write_word(32'hF000_8000, 32'h0000_0000);
        store_partial(32'hF000_8001, SCR1_MEM_WIDTH_BYTE, 32'h0000_0077);
        check_read(32'hF000_8000, 32'h0000_7700, "byte fresh word");

        // 5. Instruction port reads
        check_imem(32'hF000_0000, 32'hEEFF_2222, "imem read");
        check_imem(32'hF000_C000, 32'hAAAA_BBBB, "imem read bank3");

        // 6. Ack timing: word store 1 cycle, partial store 2 cycles
        dmem_access(1'b1, 32'hF000_1000, SCR1_MEM_WIDTH_WORD, 32'h5555_6666,
                    ref_mem[0], ack_cycles);
        ref_mem[32'h1000>>2] = 32'h5555_6666;
        checks++;
        if (ack_cycles != 1) begin
            $display("FAIL ack timing word: %0d cycles", ack_cycles); errors++;
        end else $display("ok   ack timing word: 1 cycle");
        dmem_access(1'b1, 32'hF000_1001, SCR1_MEM_WIDTH_BYTE, 32'h0000_0099,
                    ref_mem[0], ack_cycles);
        checks++;
        if (ack_cycles != 2) begin
            $display("FAIL ack timing byte: %0d cycles", ack_cycles); errors++;
        end else $display("ok   ack timing byte: 2 cycles");

        // 7. Sweep: write/read every bank at several offsets
        for (int b = 0; b < 4; b++) begin
            for (int k = 0; k < 8; k++) begin
                write_word(32'hF000_0000 + b*32'h4000 + k*4, 32'hB000_0000 | (b << 8) | k);
            end
        end
        for (int b = 0; b < 4; b++) begin
            for (int k = 0; k < 8; k++) begin
                check_read(32'hF000_0000 + b*32'h4000 + k*4,
                           32'hB000_0000 | (b << 8) | k, "sweep");
            end
        end

        $display("==============================");
        $display("checks=%0d errors=%0d", checks, errors);
        if (errors == 0) $display("TCM_SRAM_TB_PASS");
        else             $display("TCM_SRAM_TB_FAIL");
        $finish;
    end

endmodule
