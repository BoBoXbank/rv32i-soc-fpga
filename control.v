// control.v — main decoder + ALU decoder
//
// Supported instructions
//   R-type : ADD SUB AND OR XOR SLT SLL SRL
//   I-type : ADDI ANDI ORI XORI SLTI SLLI SRLI, LW, JALR
//   S-type : SW
//   B-type : BEQ BNE
//   U-type : LUI
//   J-type : JAL
// Anything else raises `illegal` (used by the testbenches; ignored on the FPGA).
module control (
    input  wire [6:0] opcode,
    input  wire [2:0] funct3,
    input  wire       funct7_5,
    output reg        reg_write,
    output reg  [2:0] imm_src,      // 0:I 1:S 2:B 3:U 4:J
    output reg        alu_src,      // 0: rs2, 1: immediate
    output reg        mem_write,
    output reg  [1:0] result_src,   // 0:ALU 1:Mem 2:PC+4 3:Imm
    output reg        branch,
    output reg        jump,
    output reg        jalr,
    output reg  [3:0] alu_ctrl,
    output reg        illegal
);
    localparam OP_R = 7'b0110011, OP_I = 7'b0010011, OP_LOAD  = 7'b0000011,
               OP_STORE = 7'b0100011, OP_BRANCH = 7'b1100011,
               OP_JAL = 7'b1101111, OP_JALR = 7'b1100111, OP_LUI = 7'b0110111;

    localparam ALU_ADD = 4'd0, ALU_SUB = 4'd1, ALU_AND = 4'd2, ALU_OR  = 4'd3,
               ALU_XOR = 4'd4, ALU_SLT = 4'd5, ALU_SLL = 4'd6, ALU_SRL = 4'd7;

    reg [1:0] alu_op;               // 00: add, 01: sub, 10: use funct3

    // ---------------- Main decoder ----------------
    always @(*) begin
        reg_write  = 1'b0;
        imm_src    = 3'd0;
        alu_src    = 1'b0;
        mem_write  = 1'b0;
        result_src = 2'd0;
        branch     = 1'b0;
        jump       = 1'b0;
        jalr       = 1'b0;
        alu_op     = 2'b00;
        illegal    = 1'b0;

        case (opcode)
            OP_R: begin
                reg_write = 1'b1;
                alu_op    = 2'b10;
                // only ADD/SUB may have funct7[5] = 1 here (no SRA); funct3 011 = SLTU
                if (funct3 == 3'b011)                         illegal = 1'b1;
                if (funct7_5 && (funct3 != 3'b000))           illegal = 1'b1;
            end
            OP_I: begin
                reg_write = 1'b1;
                alu_src   = 1'b1;
                alu_op    = 2'b10;
                if (funct3 == 3'b011)                         illegal = 1'b1;   // SLTIU
                if ((funct3 == 3'b101) && funct7_5)           illegal = 1'b1;   // SRAI
            end
            OP_LOAD: begin
                reg_write  = 1'b1;
                alu_src    = 1'b1;
                result_src = 2'd1;
                if (funct3 != 3'b010)                         illegal = 1'b1;   // LW only
            end
            OP_STORE: begin
                imm_src   = 3'd1;
                alu_src   = 1'b1;
                mem_write = (funct3 == 3'b010);
                if (funct3 != 3'b010)                         illegal = 1'b1;   // SW only
            end
            OP_BRANCH: begin
                imm_src = 3'd2;
                alu_op  = 2'b01;
                branch  = 1'b1;
                if (funct3[2:1] != 2'b00)                     illegal = 1'b1;   // BEQ/BNE only
            end
            OP_JAL: begin
                reg_write  = 1'b1;
                imm_src    = 3'd4;
                result_src = 2'd2;
                jump       = 1'b1;
            end
            OP_JALR: begin
                reg_write  = 1'b1;
                alu_src    = 1'b1;
                result_src = 2'd2;
                jump       = 1'b1;
                jalr       = 1'b1;
            end
            OP_LUI: begin
                reg_write  = 1'b1;
                imm_src    = 3'd3;
                result_src = 2'd3;
            end
            default: illegal = 1'b1;
        endcase
    end

    // ---------------- ALU decoder ----------------
    always @(*) begin
        case (alu_op)
            2'b00:   alu_ctrl = ALU_ADD;
            2'b01:   alu_ctrl = ALU_SUB;
            default: begin
                case (funct3)
                    // SUB only for R-type (opcode[5] = 1) with funct7[5] = 1.
                    // For ADDI, instr[30] is part of the immediate.
                    3'b000:  alu_ctrl = (opcode[5] && funct7_5) ? ALU_SUB : ALU_ADD;
                    3'b111:  alu_ctrl = ALU_AND;
                    3'b110:  alu_ctrl = ALU_OR;
                    3'b100:  alu_ctrl = ALU_XOR;
                    3'b010:  alu_ctrl = ALU_SLT;
                    3'b001:  alu_ctrl = ALU_SLL;
                    3'b101:  alu_ctrl = ALU_SRL;
                    default: alu_ctrl = ALU_ADD;
                endcase
            end
        endcase
    end
endmodule
