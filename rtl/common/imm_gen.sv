//==================================================
//imm_gen - RV32I immediate generator
//
//pulls the immediate out of an instruction and
//sign-extends it to 32 bits. five formats: I, S,
//B, U, J. instr[31] is always the sign bit, so
//sign extension can start before decode finishes
//==================================================

module imm_gen
  import rv32i_pkg::*;
(
  //opcode bits [6:0] are unused here: the decoder
  //picks the format and sends it as imm_sel_i
  /* verilator lint_off UNUSEDSIGNAL */
  input  logic [31:0]          instr_i,
  /* verilator lint_on UNUSEDSIGNAL */
  input  logic [IMM_SEL_W-1:0] imm_sel_i,
  output logic [XLEN-1:0]      imm_o
);

  //section 1: the sign bit
  //every format keeps its sign in instr[31]
  logic sign;
  assign sign = instr_i[31];

  //section 2: I and S formats
  //I: loads, OP-IMM, JALR - one 12-bit field.
  //S: stores - split so rd's slot holds imm[4:0]
  logic [XLEN-1:0] imm_i_type;
  logic [XLEN-1:0] imm_s_type;
  assign imm_i_type = {{20{sign}}, instr_i[31:20]};
  assign imm_s_type = {{20{sign}}, instr_i[31:25],
                       instr_i[11:7]};

  //section 3: B format
  //branches: 13-bit offset, bit 0 always 0, so
  //it is never stored. bits are shuffled to line
  //up with the S format
  logic [XLEN-1:0] imm_b_type;
  assign imm_b_type = {{19{sign}}, instr_i[31],
                       instr_i[7], instr_i[30:25],
                       instr_i[11:8], 1'b0};

  //section 4: U and J formats
  //U: LUI and AUIPC - the top 20 bits, low 12 zero.
  //J: JAL - 21-bit offset, bit 0 always 0
  logic [XLEN-1:0] imm_u_type;
  logic [XLEN-1:0] imm_j_type;
  assign imm_u_type = {instr_i[31:12], 12'b0};
  assign imm_j_type = {{11{sign}}, instr_i[31],
                       instr_i[19:12], instr_i[20],
                       instr_i[30:21], 1'b0};

  //section 5: format select
  always_comb begin
    unique case (imm_sel_i)
      IMM_I:   imm_o = imm_i_type;
      IMM_S:   imm_o = imm_s_type;
      IMM_B:   imm_o = imm_b_type;
      IMM_U:   imm_o = imm_u_type;
      IMM_J:   imm_o = imm_j_type;
      default: imm_o = '0;
    endcase
  end

endmodule
