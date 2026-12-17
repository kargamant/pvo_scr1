// prog_if.sv - program-load port (backdoor into the testbench memory model).
interface prog_if (input logic clk);
    logic        valid;
    logic        ready;
    logic [31:0] addr;
    logic [31:0] data;
    logic        boot;      // pulse to restart the core from the reset vector

    clocking drv_cb @(posedge clk);
        default input #1step output #1step;
        output valid, addr, data;
        input  ready;
    endclocking
endinterface
