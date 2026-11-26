// addr_decoder.v — chip selects, gated write enables and read-data MUX
//
//   0x0000_0000  IMEM  (instruction port only)
//   0x1000_0000  DMEM
//   0x2000_0000  GPIO
module addr_decoder (
    input  wire [31:0] addr,
    input  wire        we,
    input  wire [31:0] dmem_rdata,
    input  wire [31:0] gpio_rdata,
    output wire        we_dmem,
    output wire        we_gpio,
    output reg  [31:0] rdata
);
    wire sel_dmem = (addr[31:28] == 4'h1);
    wire sel_gpio = (addr[31:28] == 4'h2);

    // Only the selected device may be written.
    assign we_dmem = we & sel_dmem;
    assign we_gpio = we & sel_gpio;

    always @(*) begin
        if      (sel_dmem) rdata = dmem_rdata;
        else if (sel_gpio) rdata = gpio_rdata;
        else               rdata = 32'hDEAD_BEEF;   // unmapped read
    end
endmodule
