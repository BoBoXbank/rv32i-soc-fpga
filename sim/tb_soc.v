// tb_soc.v -- whole-SoC test for Lab 11, 4-digit counter (soc_top + main.hex + pll25_sim)
// Presses keys like a person (long presses, thousands of CPU loops) and checks
// HEX3..HEX0 (decimal digits) and LEDR (= count in binary, low 10 bits).
`timescale 1ns/1ps
module tb_soc;
    reg        CLOCK_50 = 1'b0;
    reg  [3:0] KEY = 4'b1111;          // active-low: 1 = released
    reg  [9:0] SW  = 10'd0;
    wire [9:0] LEDR;
    wire [7:0] LEDG;
    wire [6:0] HEX0, HEX1, HEX2, HEX3;

    always #10 CLOCK_50 = ~CLOCK_50;   // 50 MHz

    soc_top #(.HEXFILE("../main.hex")) dut (
        .CLOCK_50(CLOCK_50), .KEY(KEY), .SW(SW), .LEDR(LEDR), .LEDG(LEDG),
        .HEX0(HEX0), .HEX1(HEX1), .HEX2(HEX2), .HEX3(HEX3)
    );

    // expected 7-segment pattern (active-low {g..a}) -- written independently of hex7seg.v
    function [6:0] seg_of(input [3:0] d);
        case (d)
            0: seg_of = 7'h40; 1: seg_of = 7'h79; 2: seg_of = 7'h24; 3: seg_of = 7'h30;
            4: seg_of = 7'h19; 5: seg_of = 7'h12; 6: seg_of = 7'h02; 7: seg_of = 7'h78;
            8: seg_of = 7'h00; 9: seg_of = 7'h10; default: seg_of = 7'h7F;
        endcase
    endfunction

    integer errors = 0;

    // n = expected count 0..9999; checks all 4 digits and LEDR (= n, low 10 bits)
    task check(input integer n);
        reg [3:0] e0, e1, e2, e3;
        reg [13:0] nb;
        begin
            e3 = n / 1000; e2 = (n / 100) % 10; e1 = (n / 10) % 10; e0 = n % 10;
            nb = n;
            if (HEX0 !== seg_of(e0) || HEX1 !== seg_of(e1) ||
                HEX2 !== seg_of(e2) || HEX3 !== seg_of(e3) || LEDR !== nb[9:0]) begin
                $display("  FAIL t=%0t expect %04d : HEX3..0=%b %b %b %b LEDR=%0d",
                         $time, n, HEX3, HEX2, HEX1, HEX0, LEDR);
                errors = errors + 1;
            end else
                $display("  ok   t=%0t count=%04d  LEDR=%b", $time, n, LEDR);
        end
    endtask

    // press key k for hold_us microseconds, then release and wait 20 us
    task press(input integer k, input integer hold_us);
        begin
            KEY[k] = 1'b0;  #(hold_us * 1000);
            KEY[k] = 1'b1;  #(20 * 1000);
        end
    endtask

    integer i;
    initial begin
        #(30 * 1000);                          // PLL lock + reset + startup
        $display("after reset:");              check(0);

        press(0, 50); press(0, 50); press(0, 50);
        $display("KEY0 x3:");                  check(3);
        press(1, 200);                         // long press counts once
        $display("KEY1 x1 (long):");           check(2);
        press(1, 30); press(1, 30);
        $display("KEY1 x2:");                  check(0);
        press(1, 30);
        $display("KEY1 at 0000 (borrow all):"); check(9999);
        press(0, 30);
        $display("KEY0 at 9999 (carry all):");  check(0);

        for (i = 0; i < 9; i = i + 1) press(0, 30);
        $display("KEY0 x9:");                  check(9);
        press(0, 30);
        $display("KEY0 at 9 -> 10:");          check(10);
        press(0, 30);
        $display("KEY0:");                     check(11);
        press(1, 30); press(1, 30);
        $display("KEY1 x2 (10 -> 9):");        check(9);

        for (i = 0; i < 90; i = i + 1) press(0, 30);
        $display("KEY0 x90:");                 check(99);
        press(0, 30);
        $display("KEY0 at 99 -> 100:");        check(100);
        press(1, 30);
        $display("KEY1 at 100 -> 99:");        check(99);

        for (i = 0; i < 901; i = i + 1) press(0, 30);
        $display("KEY0 x901 (999 -> 1000):");  check(1000);
        press(1, 30);
        $display("KEY1 at 1000 -> 999:");      check(999);

        press(3, 5);                           // KEY3 = reset
        #(30 * 1000);
        $display("KEY3 reset:");               check(0);

        if (errors == 0) $display("tb_soc: PASS");
        else             $display("tb_soc: FAIL (%0d errors)", errors);
        $finish;
    end

    // the core must never see an unsupported instruction
    always @(posedge dut.clk)
        if (!dut.rst && dut.cpu.illegal === 1'b1) begin
            $display("  ILLEGAL instr %h at pc %h", dut.instr, dut.pc);
            errors = errors + 1;
        end
endmodule
