//=============================================================================
//alu - RV32I integer arithmetic/logic unit
//
//Purely combinational. Takes two 32-bit operands and a 4-bit op code from
//rv32i_pkg and produces one 32-bit result. No flags come out of here: branch
//comparisons live in branch_unit, which leaves this ALU free to compute the
//branch target (pc + imm) in the same cycle.
//
//HAND-WRITTEN MODULE. The port list below is the contract that tb/unit/tb_alu.sv
//and the decoder depend on - do not change it. Everything between the TODO
//markers is yours. Lesson plan: docs/tutor/01_alu.md (run `/tutor alu` in
//Claude Code to be walked through it section by section).
//
//Check your work with:   make unit MOD=alu
//=============================================================================

//SKELETON ONLY: the inputs are unused until you fill in the sections below, and
//-Wall would fail `make lint` on that. Delete this pragma, the matching lint_on
//at the bottom of the file, and the placeholder assignment once section 4 is in.
/* verilator lint_off UNUSEDSIGNAL */

module alu
  import rv32i_pkg::*;
(
  input  logic [XLEN-1:0]     a_i,      //operand A (rs1, pc, or zero - see OP_A_*)
  input  logic [XLEN-1:0]     b_i,      //operand B (rs2 or immediate - see OP_B_*)
  input  logic [ALU_OP_W-1:0] op_i,     //ALU_ADD, ALU_SUB, ... from rv32i_pkg
  output logic [XLEN-1:0]     result_o
);

  //---------------------------------------------------------------------------
  //TODO section 1 - shift amount
  //
  //RV32I shifts only ever look at the low 5 bits of operand B. Pull those out
  //into their own named signal here so the shift code below reads cleanly.
  //Question to answer in a comment: why 5 bits and not 6 or 32?
  //---------------------------------------------------------------------------


  //---------------------------------------------------------------------------
  //TODO section 2 - add / subtract
  //
  //ADD and SUB. Start with the obvious version (two operators). Once the test
  //passes, the lesson asks you to try a version that uses ONE adder for both -
  //keep whichever you can explain best in an interview.
  //---------------------------------------------------------------------------


  //---------------------------------------------------------------------------
  //TODO section 3 - set-less-than (signed and unsigned)
  //
  //SLT and SLTU return 32'd1 or 32'd0. The two differ only in how the operands
  //are interpreted. Think about what 32'hFFFF_FFFF means in each case.
  //---------------------------------------------------------------------------


  //---------------------------------------------------------------------------
  //TODO section 4 - the result mux
  //
  //One always_comb block with a case on op_i that covers all ten ALU_* codes
  //plus a default. Logic ops (AND/OR/XOR) and the three shifts go here directly.
  //
  //Watch out for SRA. `>>>` only sign-fills when the expression it sits in is
  //signed - and SystemVerilog decides that from the WHOLE expression, not just
  //the operand you wrapped in $signed(). The randomized test will catch it if
  //you get this wrong; the lesson explains why it happens.
  //---------------------------------------------------------------------------

  always_comb begin
    result_o = '0; //placeholder so the file lints before you start - replace me
  end

endmodule

/* verilator lint_on UNUSEDSIGNAL */ //SKELETON ONLY - delete with the lint_off above
