// imem.v — instruction memory (ROM), combinational read
// Loaded from a hex file: one 32-bit word per line.
module imem #(
    parameter WORDS   = 256,
    parameter AW      = 8,                 // log2(WORDS)
    parameter HEXFILE = "main.hex"
) (
    input  wire [31:0] addr,               // byte address (PC)
    output wire [31:0] instr
);
    (* ramstyle = "logic" *) reg [31:0] mem [0:WORDS-1];

    initial $readmemh(HEXFILE, mem);

    assign instr = mem[addr[AW+1:2]];
endmodule
