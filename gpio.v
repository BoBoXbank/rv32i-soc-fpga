// gpio.v — memory-mapped GPIO for the DE1 board (Lab 11: + 4 seven-segment digits)
//
//   offset  addr[4:2]  reg   dir  meaning
//   +0x00   3'b000     LED   W    bits 9:0  -> LEDR[9:0]
//   +0x04   3'b001     SW    R    bits 9:0  <- SW[9:0]
//   +0x08   3'b010     KEY   R    bits 3:0  <- KEY[3:0], 1 = pressed
//   +0x0C   3'b011     HEX0  W    bits 3:0  -> hex7seg -> HEX0[6:0]
//   +0x10   3'b100     HEX1  W    bits 3:0  -> hex7seg -> HEX1[6:0]
//   +0x14   3'b101     HEX2  W    bits 3:0  -> hex7seg -> HEX2[6:0]
//   +0x18   3'b110     HEX3  W    bits 3:0  -> hex7seg -> HEX3[6:0]
//
// 7 registers do not fit in addr[3:2] (only 4 codes), so the select is now addr[4:2].
// Write-only registers (LED, HEX0-3) read back as 0; writes to SW/KEY are ignored.
module gpio (
    input  wire        clk,
    input  wire        rst,
    input  wire        we,             // we_gpio from the address decoder
    input  wire [4:2]  addr,           // register select (word offset)
    input  wire [31:0] wdata,
    output reg  [31:0] rdata,
    // board
    input  wire [9:0]  sw,
    input  wire [3:0]  key_n,          // active-low push buttons
    output wire [9:0]  led,
    output wire [6:0]  hex0,           // active-low segments {g,f,e,d,c,b,a}
    output wire [6:0]  hex1,
    output wire [6:0]  hex2,
    output wire [6:0]  hex3
);
    // ---------------- Output registers ----------------
    // Registers hold the value after the single-cycle SW instruction is over.
    reg [9:0] led_reg;
    reg [3:0] hex0_reg, hex1_reg, hex2_reg, hex3_reg;

    always @(posedge clk) begin
        if (rst) begin
            led_reg  <= 10'd0;
            hex0_reg <= 4'd0;          // all digits show 0 after reset
            hex1_reg <= 4'd0;
            hex2_reg <= 4'd0;
            hex3_reg <= 4'd0;
        end else if (we) begin
            case (addr)
                3'b000:  led_reg  <= wdata[9:0];
                3'b011:  hex0_reg <= wdata[3:0];
                3'b100:  hex1_reg <= wdata[3:0];
                3'b101:  hex2_reg <= wdata[3:0];
                3'b110:  hex3_reg <= wdata[3:0];
                default: ;                       // SW, KEY read-only; 3'b111 unused
            endcase
        end
    end

    // ---------------- Inputs: 2-flip-flop synchronizers ----------------
    // KEY/SW are asynchronous to clk; two FFs reduce the metastability risk.
    // (This is not a debouncer — the program handles one press = one count.)
    reg [9:0] sw_meta,  sw_sync;
    reg [3:0] key_meta, key_sync;

    always @(posedge clk) begin
        sw_meta  <= sw;
        sw_sync  <= sw_meta;
        key_meta <= ~key_n;                      // invert: 1 = pressed
        key_sync <= key_meta;
    end

    // ---------------- Read MUX ----------------
    always @(*) begin
        case (addr)
            3'b001:  rdata = {22'd0, sw_sync};
            3'b010:  rdata = {28'd0, key_sync};
            default: rdata = 32'd0;              // LED / HEX are write-only
        endcase
    end

    // ---------------- Pins ----------------
    assign led = led_reg;

    // one decoder per digit: number (4 bits) -> segments (7 bits)
    hex7seg h0 (.hex(hex0_reg), .seg(hex0));
    hex7seg h1 (.hex(hex1_reg), .seg(hex1));
    hex7seg h2 (.hex(hex2_reg), .seg(hex2));
    hex7seg h3 (.hex(hex3_reg), .seg(hex3));

endmodule
