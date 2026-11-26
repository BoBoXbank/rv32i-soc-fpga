// soc_top.v — RV32I single-cycle SoC for the Altera DE1 board (Cyclone II EP2C20F484C7)
// Lab 11: up/down counter 0-9 on a 7-segment display
//
//   KEY[0]  : program input  (count up)
//   KEY[1]  : program input  (count down)
//   KEY[3]  : reset          (moved here from KEY[1], which the program now uses)
//   LEDR    : LED register   (the program shows the count in binary)
//   HEX0-3  : 7-segment digits, one GPIO register each (HEX0 = count, HEX3-HEX1 = 0)
//   LEDG    : LEDG[3:0] show the keys that are pressed, LEDG[7] shows reset
//   Clock   : 25 MHz from pll25 (ALTPLL made with the MegaWizard, CLOCK_50 x 1/2)
module soc_top #(
    parameter HEXFILE = "main.hex"
) (
    input  wire       CLOCK_50,
    input  wire [3:0] KEY,
    input  wire [9:0] SW,
    output wire [9:0] LEDR,
    output wire [7:0] LEDG,
    output wire [6:0] HEX0,
    output wire [6:0] HEX1,
    output wire [6:0] HEX2,
    output wire [6:0] HEX3
);
    // ---------------- Clock ----------------
    // The whole SoC runs on 25 MHz from the PLL (CLOCK_50 / 2).
    wire clk, pll_locked;

    pll25 pll_u (
        .inclk0(CLOCK_50), .c0(clk), .locked(pll_locked)
    );

    // ---------------- Reset ----------------
    // reset = PLL not locked  OR  KEY[3] pressed  (plus 15 clocks after lock).
    // KEY[3] goes through 2 FFs so rst changes on a clk edge only.
    reg [3:0] por_cnt = 4'd0;
    reg [1:0] rst_key = 2'b11;
    always @(posedge clk or negedge pll_locked) begin
        if (!pll_locked) begin
            por_cnt <= 4'd0;
            rst_key <= 2'b11;
        end else begin
            if (por_cnt != 4'hF)
                por_cnt <= por_cnt + 4'd1;
            rst_key <= {rst_key[0], ~KEY[3]};
        end
    end
    wire rst = (por_cnt != 4'hF) | rst_key[1];

    // ---------------- CPU ----------------
    wire [31:0] pc, instr;
    wire [31:0] addr, wdata, rdata;
    wire        we, illegal;

    rv32i_core cpu (
        .clk(clk), .rst(rst),
        .pc(pc), .instr(instr),
        .mem_addr(addr), .mem_wdata(wdata), .mem_we(we), .mem_rdata(rdata),
        .illegal(illegal)
    );

    // ---------------- Memories ----------------
    imem #(.WORDS(256), .AW(8), .HEXFILE(HEXFILE)) imem_u (
        .addr(pc), .instr(instr)
    );

    wire        we_dmem, we_gpio;
    wire [31:0] dmem_rdata, gpio_rdata;

    dmem #(.WORDS(64), .AW(6)) dmem_u (
        .clk(clk), .we(we_dmem), .addr(addr), .wdata(wdata), .rdata(dmem_rdata)
    );

    // ---------------- Bus ----------------
    addr_decoder dec (
        .addr(addr), .we(we),
        .dmem_rdata(dmem_rdata), .gpio_rdata(gpio_rdata),
        .we_dmem(we_dmem), .we_gpio(we_gpio), .rdata(rdata)
    );

    // ---------------- GPIO ----------------
    // addr[4:2] selects one of 7 registers (was addr[3:2] for 3 registers)
    gpio gpio_u (
        .clk(clk), .rst(rst),
        .we(we_gpio), .addr(addr[4:2]), .wdata(wdata), .rdata(gpio_rdata),
        .sw(SW), .key_n(KEY),
        .led(LEDR),
        .hex0(HEX0), .hex1(HEX1), .hex2(HEX2), .hex3(HEX3)
    );

    assign LEDG = {rst, 3'b000, ~KEY};
endmodule
