// hex7seg.v — 4-bit value -> 7-segment pattern for one DE1 digit
//
//   seg[0] = a, seg[1] = b, ... seg[6] = g        (same bit order as the HEXn pins)
//   active-low: 0 = segment ON  (the DE1 displays are common-anode)
//
//        a
//       ---
//    f |   | b
//       -g-
//    e |   | c
//       ---
//        d
//
// Pure combinational logic. The CPU only stores the 4-bit number in a GPIO register;
// the pattern is made here, so the C program needs no lookup table (it could not read
// one anyway: .rodata would be in IMEM, which the data bus cannot reach).
module hex7seg (
    input  wire [3:0] hex,
    output reg  [6:0] seg          // {g,f,e,d,c,b,a}
);
    always @(*) begin
        case (hex)
            4'h0: seg = 7'b1000000;
            4'h1: seg = 7'b1111001;
            4'h2: seg = 7'b0100100;
            4'h3: seg = 7'b0110000;
            4'h4: seg = 7'b0011001;
            4'h5: seg = 7'b0010010;
            4'h6: seg = 7'b0000010;
            4'h7: seg = 7'b1111000;
            4'h8: seg = 7'b0000000;
            4'h9: seg = 7'b0010000;
            4'hA: seg = 7'b0001000;
            4'hB: seg = 7'b0000011;
            4'hC: seg = 7'b1000110;
            4'hD: seg = 7'b0100001;
            4'hE: seg = 7'b0000110;
            default: seg = 7'b0001110;  // F
        endcase
    end
endmodule
