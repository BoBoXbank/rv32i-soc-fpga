// pll25_sim.v -- SIMULATION ONLY stand-in for the ALTPLL pll25 (Icarus has no altpll).
// Do NOT add this file to Quartus. c0 = inclk0 / 2 (25 MHz), locked after 10 input clocks.
`timescale 1ns/1ps
module pll25 (input inclk0, output reg c0 = 1'b0, output reg locked = 1'b0);
    integer n = 0;
    always @(posedge inclk0) begin
        c0 <= ~c0;
        n  = n + 1;
        if (n == 10) locked <= 1'b1;
    end
endmodule
