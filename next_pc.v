// next_pc.v — select the next program counter
//   normal            : PC + 4
//   taken branch, JAL : PC + imm
//   JALR              : (rs1 + imm) & ~1     (rs1 + imm comes from the ALU)
module next_pc (
    input  wire [31:0] pc,
    input  wire [31:0] imm,
    input  wire [31:0] alu_result,
    input  wire        zero,
    input  wire [2:0]  funct3,
    input  wire        branch,
    input  wire        jump,
    input  wire        jalr,
    output wire [31:0] pc_plus4,
    output reg  [31:0] pc_next
);
    wire        branch_taken = branch & ((funct3 == 3'b000) ?  zero :    // BEQ
                                         (funct3 == 3'b001) ? ~zero :    // BNE
                                                               1'b0);
    wire [31:0] pc_target    = pc + imm;

    assign pc_plus4 = pc + 32'd4;

    always @(*) begin
        if (jalr)                      pc_next = {alu_result[31:1], 1'b0};
        else if (jump || branch_taken) pc_next = pc_target;
        else                           pc_next = pc_plus4;
    end
endmodule
