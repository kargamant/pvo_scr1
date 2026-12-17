// rvfi_tap.sv - L2 retire tap (TB-side, no RTL change).
//
// Emits one line per retired instruction in the rvfi-lite format the reference model uses:
//     RVFI <order> <pc> <pc_next> <rd_addr> <rd_wdata> <trap>
// Enable with -DSCR1_RVFI_TAP and give the log with +rvfi_log=<file>.
//
// The tap only reads EXU/pipe_top signals that already exist; nothing in the core changes.
module rvfi_tap (
    input  logic                  clk,
    input  logic                  rst_n,
    input  logic                  instret_i,       // exu_queue_vd & exu_rdy
    input  logic [`SCR1_XLEN-1:0] pc_i,            // curr_pc
    input  logic                  pc_new_req_i,    // architectural redirect this cycle
    input  logic [`SCR1_XLEN-1:0] pc_new_i,        // redirect target
    input  logic                  jb_taken_i,      // resolved taken branch/jump
    input  logic [`SCR1_XLEN-1:0] jb_new_pc_i,     // its architectural target
    input  logic                  instr_rvc_i,     // exu_queue.instr_rvc
    input  logic                  wb_req_i,        // exu2mprf_w_req
    input  logic [4:0]            rd_addr_i,       // exu2mprf_rd_addr
    input  logic [`SCR1_XLEN-1:0] rd_data_i,       // exu2mprf_rd_data
    input  logic                  exc_i,           // exu2pipe_exc_req
    // observed stream (for UVM monitors); all valid when valid_o is high
    output logic                  valid_o,
    output logic [31:0]           pc_o,
    output logic [31:0]           pc_next_o,
    output logic [4:0]            rd_addr_o,
    output logic [31:0]           rd_wdata_o,
    output logic                  trap_o
);
    int          f;
    string       path;
    longint      order;
    logic [`SCR1_XLEN-1:0] pc_next;
    logic        logging;

    initial begin
        order   = 0;
        logging = $value$plusargs("rvfi_log=%s", path);   // log only when asked
        f = 0;
        if (logging) begin
            f = $fopen(path, "w");
            if (f == 0) begin
                $display("RVFI_TAP: cannot open %s", path);
                logging = 1'b0;
            end
        end
    end

    // Capture the whole retire record atomically at the retiring edge, then present it for
    // exactly one cycle: every field belongs to the same instruction regardless of how the
    // simulator schedules combinational updates against the clock edge.
    logic                  rec_vd;
    logic [`SCR1_XLEN-1:0] rec_pc, rec_pc_next, rec_rd_data;
    logic [4:0]            rec_rd_addr;
    logic                  rec_trap;

    assign pc_next = jb_taken_i ? jb_new_pc_i : (pc_i + (instr_rvc_i ? 32'd2 : 32'd4));

    always_ff @(posedge clk, negedge rst_n) begin
        if (~rst_n) begin
            valid_o    <= 1'b0;
            rec_vd     <= 1'b0;
            pc_o       <= '0;
            pc_next_o  <= '0;
            rd_addr_o  <= '0;
            rd_wdata_o <= '0;
            trap_o     <= 1'b0;
        end else begin
            valid_o    <= rec_vd;           // the record captured last cycle
            pc_o       <= rec_pc;
            pc_next_o  <= rec_pc_next;
            rd_addr_o  <= rec_rd_addr;
            rd_wdata_o <= rec_rd_data;
            trap_o     <= rec_trap;
            rec_vd     <= instret_i;
            if (instret_i) begin
                rec_pc      <= pc_i;
                rec_pc_next <= pc_next;
                rec_rd_addr <= (wb_req_i && (rd_addr_i != 0)) ? rd_addr_i : 5'd0;
                rec_rd_data <= (wb_req_i && (rd_addr_i != 0)) ? rd_data_i : 32'd0;
                rec_trap    <= exc_i;
            end
        end
    end

    // optional file log (used by the non-UVM L2 flow), keyed to the same captured record
    always @(posedge clk) begin
        if (rst_n && instret_i) begin
            if (logging) begin
                $fwrite(f, "RVFI %0d %0d %0d %0d %0d %0d\n", order,
                        pc_i, pc_next,
                        (wb_req_i && (rd_addr_i != 0)) ? rd_addr_i : 0,
                        (wb_req_i && (rd_addr_i != 0)) ? rd_data_i : 0,
                        exc_i ? 1 : 0);
            end
            order = order + 1;
        end
    end

    final begin
        if (f != 0) $fclose(f);
        $display("RVFI_TAP: %0d retired instructions written", order);
    end
endmodule
