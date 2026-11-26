// rv32i_core.v — RV32I single-cycle processor core (datapath + control)
module rv32i_core (
    input  wire        clk,
    input  wire        rst,
    // instruction port
    output wire [31:0] pc,
    input  wire [31:0] instr,
    // data bus
    output wire [31:0] mem_addr,
    output wire [31:0] mem_wdata,
    output wire        mem_we,
    input  wire [31:0] mem_rdata,
    // debug
    output wire        illegal
);
    // ---------------- Program counter ----------------
    reg  [31:0] pc_reg;
    wire [31:0] pc_next, pc_plus4;

    always @(posedge clk) begin
        if (rst) pc_reg <= 32'd0;
        else     pc_reg <= pc_next;
    end
    assign pc = pc_reg;

    // ---------------- Instruction fields ----------------
    wire [6:0] opcode = instr[6:0];
    wire [4:0] rd     = instr[11:7];
    wire [2:0] funct3 = instr[14:12];
    wire [4:0] rs1    = instr[19:15];
    wire [4:0] rs2    = instr[24:20];

    // ---------------- Control ----------------
    wire       reg_write, alu_src, mem_write, branch, jump, jalr;
    wire [2:0] imm_src;
    wire [1:0] result_src;
    wire [3:0] alu_ctrl;

    control ctl (
        .opcode(opcode), .funct3(funct3), .funct7_5(instr[30]),
        .reg_write(reg_write), .imm_src(imm_src), .alu_src(alu_src),
        .mem_write(mem_write), .result_src(result_src),
        .branch(branch), .jump(jump), .jalr(jalr),
        .alu_ctrl(alu_ctrl), .illegal(illegal)
    );

    // ---------------- Datapath ----------------
    wire [31:0] rd1, rd2, imm, alu_result;
    wire        zero;
    reg  [31:0] result;

    regfile rf (
        .clk(clk), .we(reg_write & ~rst),
        .ra1(rs1), .ra2(rs2), .wa(rd), .wd(result),
        .rd1(rd1), .rd2(rd2)
    );

    imm_gen ig (.instr(instr), .imm_src(imm_src), .imm(imm));

    wire [31:0] src_b = alu_src ? imm : rd2;

    alu alu_u (.a(rd1), .b(src_b), .alu_ctrl(alu_ctrl), .result(alu_result), .zero(zero));

    next_pc npc (
        .pc(pc_reg), .imm(imm), .alu_result(alu_result), .zero(zero),
        .funct3(funct3), .branch(branch), .jump(jump), .jalr(jalr),
        .pc_plus4(pc_plus4), .pc_next(pc_next)
    );

    // Result MUX: value written back to rd
    always @(*) begin
        case (result_src)
            2'd0:    result = alu_result;
            2'd1:    result = mem_rdata;
            2'd2:    result = pc_plus4;
            default: result = imm;
        endcase
    end

    // ---------------- Data bus ----------------
    assign mem_addr  = alu_result;
    assign mem_wdata = rd2;
    assign mem_we    = mem_write & ~rst;
endmodule
