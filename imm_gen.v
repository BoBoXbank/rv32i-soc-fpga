// imm_gen.v — extract and sign-extend the immediate
// imm_src: 0 = I, 1 = S, 2 = B, 3 = U, 4 = J
module imm_gen (
    input  wire [31:0] instr,
    input  wire [2:0]  imm_src,
    output reg  [31:0] imm
);
    always @(*) begin
        case (imm_src)
            3'd0:    imm = {{20{instr[31]}}, instr[31:20]};
            3'd1:    imm = {{20{instr[31]}}, instr[31:25], instr[11:7]};
            3'd2:    imm = {{20{instr[31]}}, instr[7], instr[30:25], instr[11:8], 1'b0};
            3'd3:    imm = {instr[31:12], 12'b0};
            3'd4:    imm = {{12{instr[31]}}, instr[19:12], instr[20], instr[30:21], 1'b0};
            default: imm = 32'd0;
        endcase
    end
endmodule
