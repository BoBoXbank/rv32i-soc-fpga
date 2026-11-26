// dmem.v — data memory (RAM): combinational read, write on the rising clock edge
// Built from logic (not block RAM) because a single-cycle CPU needs asynchronous read.
module dmem #(
    parameter WORDS = 64,
    parameter AW    = 6                    // log2(WORDS)
) (
    input  wire        clk,
    input  wire        we,
    input  wire [31:0] addr,               // byte address
    input  wire [31:0] wdata,
    output wire [31:0] rdata
);
    (* ramstyle = "logic" *) reg [31:0] mem [0:WORDS-1];

    always @(posedge clk) begin
        if (we)
            mem[addr[AW+1:2]] <= wdata;
    end

    assign rdata = mem[addr[AW+1:2]];
endmodule
