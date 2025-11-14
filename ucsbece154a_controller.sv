module ucsbece154a_controller (
    input logic     [6:0] op_i, 
    input logic     [2:0] funct3_i,
    input logic           funct7b5_i,
    input logic	          Zero_i,
    output logic          RegWrite_o,
    output logic    [2:0] ImmSrc_o,
    output logic          ALUSrc_o,
    output logic    [2:0] ALUControl_o,
    output logic          MemWrite_o,
    output logic    [1:0] ResultSrc_o,
    output logic          PCSrc_o
);

 `include "ucsbece154a_defines.svh"

 logic [11:0] controls;
 logic Branch, Jump;
 logic [1:0] ALUOp;

 assign {RegWrite_o,	
	ImmSrc_o,
        ALUSrc_o,
        MemWrite_o,
        ResultSrc_o,
	Branch, 
	ALUOp,
	Jump} = controls;

 // Main Decoder
 always_comb begin
   case (op_i)
	// RegWrite_ImmSrc_ALUSrc_MemWrite_ResultSrc_Branch_ALUOp_Jump
	instr_lw_op:        controls = 12'b1_000_1_0_01_0_00_0;  // lw      
	instr_sw_op:        controls = 12'b0_001_1_1_00_0_00_0;  // sw (ResultSrc=XX)
	instr_Rtype_op:     controls = 12'b1_000_0_0_00_0_10_0;  // R-type (ImmSrc=XX)
	instr_beq_op:       controls = 12'b0_010_0_0_00_1_01_0;  // beq (ResultSrc=XX)
	instr_ItypeALU_op:  controls = 12'b1_000_1_0_00_0_10_0;  // I-type ALU
	instr_jal_op:       controls = 12'b1_011_0_0_10_0_00_1;  // jal (ImmSrc=XX for jtype)
	instr_lui_op:       controls = 12'b1_100_0_0_11_0_00_0;  // lui (ALUSrc=X, ALUOp=XX)
	default:            controls = 12'bx_xxx_x_x_xx_x_xx_x; 
   endcase
 end

 // ALU Decoder
 logic RtypeSub;
 assign RtypeSub = funct7b5_i & op_i[5];

 always_comb begin
 case(ALUOp)
   ALUop_mem:                 ALUControl_o = ALUcontrol_add;  // ADD for lw/sw
   ALUop_beq:                 ALUControl_o = ALUcontrol_sub;  // SUB for beq
   ALUop_other: 
       case(funct3_i)
           instr_addsub_funct3: 
                 if(RtypeSub) ALUControl_o = ALUcontrol_sub;  // SUB
                 else         ALUControl_o = ALUcontrol_add;  // ADD
           instr_slt_funct3:  ALUControl_o = ALUcontrol_slt;  // SLT
           instr_or_funct3:   ALUControl_o = ALUcontrol_or;   // OR
           instr_and_funct3:  ALUControl_o = ALUcontrol_and;  // AND
           default:           ALUControl_o = ALUcontrol_add;
       endcase
   default: 
      ALUControl_o =ALUcontrol_add;
 endcase
 end

 // PCSrc Generation
 assign PCSrc_o = (Branch & Zero_i) | Jump; 

endmodule
