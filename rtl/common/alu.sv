module alu
  import rv32i_pkg::*;
(
  input  logic [XLEN-1:0]     a_i,
  input  logic [XLEN-1:0]     b_i,
  input  logic [ALU_OP_W-1:0] op_i,
  output logic [XLEN-1:0]     result_o
);

  //section 1 - shift amount
  //5 bits = 0 to 31, enough for every bit position in a 32-bit register.
  //6 bits would be RV64 (64-bit regs). Shifting by 32+ means nothing here,
  //so the spec ignores b_i[31:5] and SLLI/SRLI/SRAI only encode 5 bits.
  logic [4:0] shamt;
  assign shamt = b_i[4:0];

  //section 2 - add / subtract
  //two's complement: a - b = a + ~b + 1, so the same adder hardware works
  //for both. Overflow just wraps around, RV32I has no overflow flag.
  logic [XLEN-1:0] sum;
  logic [XLEN-1:0] diff;
  assign sum  = a_i + b_i;
  assign diff = a_i - b_i;

  //section 3 - set-less-than
  //same bits, different meaning: 32'hFFFF_FFFF is -1 signed but
  //4,294,967,295 unsigned. So -1 < 1 is true for SLT, false for SLTU.
  logic signed [XLEN-1:0] a_signed;
  logic signed [XLEN-1:0] b_signed;
  assign a_signed = a_i;
  assign b_signed = b_i;

  //overflow trap: diff[31] alone is NOT a safe "a < b" check.
  //ex: a = 32'h8000_0000 (most negative), b = 1, so a - b wraps to positive.
  //a signed compare avoids this. In gates it is a 2:1 mux:
  //signs differ -> answer is a[31], signs match -> diff[31] is safe.
  logic slt_bit;
  logic sltu_bit;
  assign slt_bit  = (a_signed < b_signed);  //signed compare
  assign sltu_bit = (a_i < b_i);            //unsigned compare (borrow out)

  //result is a full register value, so zero-extend the 1-bit answer
  logic [XLEN-1:0] slt_result;
  logic [XLEN-1:0] sltu_result;
  assign slt_result  = {{(XLEN-1){1'b0}}, slt_bit};
  assign sltu_result = {{(XLEN-1){1'b0}}, sltu_bit};

  //shifters
  //SLL/SRL fill with 0s. SRA fills with the sign bit (a_i[31]).
  //SRA gets its own line on purpose: SV decides signedness from the WHOLE
  //expression, so putting it in a ternary next to an unsigned SRL turns
  //$signed() back into unsigned and >>> fills with 0s instead of the sign.
  logic [XLEN-1:0] sll_result;
  logic [XLEN-1:0] srl_result;
  logic [XLEN-1:0] sra_result;
  assign sll_result = a_i << shamt;
  assign srl_result = a_i >> shamt;
  assign sra_result = a_signed >>> shamt;

  //section 4 - the result mux
  //every unit above computes all the time in parallel. This case is the
  //mux: op_i is the select, each arm is one mux input.
  //default before the case + default arm = output driven on every path,
  //so no latch gets inferred.
  always_comb begin
    result_o = '0;
    case (op_i)
      ALU_ADD:  result_o = sum;
      ALU_SUB:  result_o = diff;
      ALU_AND:  result_o = a_i & b_i;
      ALU_OR:   result_o = a_i | b_i;
      ALU_XOR:  result_o = a_i ^ b_i;
      ALU_SLL:  result_o = sll_result;
      ALU_SRL:  result_o = srl_result;
      ALU_SRA:  result_o = sra_result;
      ALU_SLT:  result_o = slt_result;
      ALU_SLTU: result_o = sltu_result;
      default:  result_o = '0;  //unused op codes output 0
    endcase
  end

endmodule
