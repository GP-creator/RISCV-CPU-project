//==================================================
//branch_unit - RV32I branch condition
//
//decides whether a branch is taken. it is its own
//comparator, not the ALU, because the ALU is busy
//computing the branch target (pc + imm) in the
//same cycle. the core ANDs take_o with is_branch
//==================================================
module branch_unit
  import rv32i_pkg::*;
(
  input  logic [XLEN-1:0] rs1_i,
  input  logic [XLEN-1:0] rs2_i,
  input  logic [2:0]      funct3_i,
  output logic            take_o
);

  //section 1: three primitive comparisons
  //every branch condition is one of these or its
  //opposite
  logic eq;
  logic lt;
  logic ltu;
  assign eq  = (rs1_i == rs2_i);
  assign lt  = $signed(rs1_i) < $signed(rs2_i);
  assign ltu = rs1_i < rs2_i;

  //section 2: the six conditions
  //BNE, BGE, BGEU are the inverses of BEQ, BLT,
  //BLTU. 010 and 011 are reserved: never taken
  //(the decoder flags them illegal)
  always_comb begin
    unique case (funct3_i)
      F3_BEQ:  take_o = eq;
      F3_BNE:  take_o = !eq;
      F3_BLT:  take_o = lt;
      F3_BGE:  take_o = !lt;
      F3_BLTU: take_o = ltu;
      F3_BGEU: take_o = !ltu;
      default: take_o = 1'b0;
    endcase
  end

endmodule
