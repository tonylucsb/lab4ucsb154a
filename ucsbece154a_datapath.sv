module ucsbece154a_datapath (
    input  logic        clk, reset_i,
    input  logic        PCSrc_i,
    output logic [31:0] PC_o,
    input  logic [31:0] Instr_i,
    input  logic        RegWrite_i,
    input  logic  [2:0] ImmSrc_i,
    input  logic        ALUSrc_i,
    input  logic  [2:0] ALUControl_i,
    output logic        Zero_o,
    output logic [31:0] ALUResult_o, WriteData_o,
    input  logic [31:0] ReadData_i,
    input  logic  [1:0] ResultSrc_i
);

`include "ucsbece154a_defines.svh"

// Internal signals
logic [31:0] PCNext, PCPlus4, PCTarget;
logic [31:0] ImmExt;
logic [31:0] SrcA, SrcB;
logic [31:0] Result;
logic [31:0] RD1, RD2;
logic        ALU_overflow, ALU_carry, ALU_negative;

// Program Counter
always_ff @(posedge clk) begin
    if (reset_i)
        PC_o <= 32'h00000000;
    else
        PC_o <= PCNext;
end

// PC+4 adder
assign PCPlus4 = PC_o + 32'd4;

// PC target adder
assign PCTarget = PC_o + ImmExt;

// PC mux
assign PCNext = PCSrc_i ? PCTarget : PCPlus4;

// Register File
ucsbece154a_rf rf (
    .clk(clk),
    .a1_i(Instr_i[19:15]),   // rs1
    .a2_i(Instr_i[24:20]),   // rs2
    .a3_i(Instr_i[11:7]),    // rd
    .rd1_o(RD1),
    .rd2_o(RD2),
    .we3_i(RegWrite_i),
    .wd3_i(Result)
);

// Extend Unit
always_comb begin
    case (ImmSrc_i)
        imm_Itype: ImmExt = {{20{Instr_i[31]}}, Instr_i[31:20]};  // I-type
        imm_Stype: ImmExt = {{20{Instr_i[31]}}, Instr_i[31:25], Instr_i[11:7]};  // S-type
        imm_Btype: ImmExt = {{20{Instr_i[31]}}, Instr_i[7], Instr_i[30:25], Instr_i[11:8], 1'b0};  // B-type
        imm_Jtype: ImmExt = {{12{Instr_i[31]}}, Instr_i[19:12], Instr_i[20], Instr_i[30:21], 1'b0};  // J-type
        imm_Utype: ImmExt = {Instr_i[31:12], 12'b0};  // U-type
        default:   ImmExt = 32'hxxxxxxxx;
    endcase
end

// ALU inputs
assign SrcA = RD1;
assign SrcB = ALUSrc_i ? ImmExt : RD2;
assign WriteData_o = RD2;

// ALU
ucsbece154a_alu alu (
    .a(SrcA),
    .b(SrcB),
    .f(ALUControl_i),
    .result(ALUResult_o),
    .zero(Zero_o),
    .overflow(ALU_overflow),
    .carry(ALU_carry),
    .negative(ALU_negative)
);

// Result mux
always_comb begin
    case (ResultSrc_i)
        ResultSrc_ALU:  Result = ALUResult_o;
        ResultSrc_load: Result = ReadData_i;
        ResultSrc_jal:  Result = PCPlus4;
        ResultSrc_lui:  Result = ImmExt;
        default:        Result = 32'hxxxxxxxx;
    endcase
end

endmodule
