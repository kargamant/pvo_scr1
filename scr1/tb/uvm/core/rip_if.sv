// rip_if.sv - retire-presence interface: the DUT's committed-instruction stream.
interface rip_if (input logic clk);
    logic        rst_n;
    logic        valid;
    logic [31:0] pc;
    logic [31:0] pc_next;
    logic [4:0]  rd_addr;
    logic [31:0] rd_wdata;
    logic        trap;

    clocking mon_cb @(posedge clk);
        default input #1step;
        input valid, pc, pc_next, rd_addr, rd_wdata, trap;
    endclocking
endinterface
