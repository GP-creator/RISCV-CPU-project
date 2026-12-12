//=============================================================================
//tb_alu - self-checking unit testbench for rtl/common/alu.sv
//
//Written from the RV32I spec and the alu port list only, never from the RTL,
//so a misreading of the spec in the design does not get copied into the check.
//
//Three phases:
//  1. directed corner vectors for every op (0, 1, -1, INT_MIN, INT_MAX, shift
//     amounts 0/1/31, and B values with bits set above [4:0] for shifts)
//  2. NUM_RANDOM random vectors, ops drawn uniformly, operands biased toward
//     the corner values a third of the time
//  3. a per-op hit report, so a pass with zero SRA vectors cannot look green
//
//The reference model below deliberately computes everything a different way
//than an RTL engineer would write it (64-bit widening, explicit sign-fill) so
//that the two are not wrong in the same way.
//
//Run:  make unit MOD=alu            (seed fixed at 1)
//      make unit MOD=alu SEED=1234  (any seed; failures print the seed)
//=============================================================================
module tb_alu;
  import rv32i_pkg::*;

  localparam int NUM_RANDOM = 20000;

  logic [XLEN-1:0]     a, b, result;
  logic [ALU_OP_W-1:0] op;

  alu dut (
    .a_i      (a),
    .b_i      (b),
    .op_i     (op),
    .result_o (result)
  );

  //the ten legal op codes, so random selection never picks a hole in the encoding
  logic [ALU_OP_W-1:0] ops [10] = '{ALU_ADD, ALU_SUB, ALU_SLL, ALU_SLT, ALU_SLTU,
                                    ALU_XOR, ALU_SRL, ALU_SRA, ALU_OR,  ALU_AND};

  //operand values most likely to expose sign, carry, and shift-width bugs
  logic [XLEN-1:0] corners [12] = '{32'h0000_0000, 32'h0000_0001, 32'hFFFF_FFFF,
                                    32'h8000_0000, 32'h7FFF_FFFF, 32'h0000_001F,
                                    32'h0000_0020, 32'h0000_0021, 32'hFFFF_FFE0,
                                    32'h5555_5555, 32'hAAAA_AAAA, 32'h8000_0001};

  int errors = 0;
  int checks = 0;
  int hits [10];

  function automatic string op_name(logic [ALU_OP_W-1:0] o);
    case (o)
      ALU_ADD:  return "ADD";
      ALU_SUB:  return "SUB";
      ALU_SLL:  return "SLL";
      ALU_SLT:  return "SLT";
      ALU_SLTU: return "SLTU";
      ALU_XOR:  return "XOR";
      ALU_SRL:  return "SRL";
      ALU_SRA:  return "SRA";
      ALU_OR:   return "OR";
      ALU_AND:  return "AND";
      default:  return "???";
    endcase
  endfunction

  //reference model
  function automatic logic [XLEN-1:0] model(logic [XLEN-1:0] x, logic [XLEN-1:0] y,
                                            logic [ALU_OP_W-1:0] o);
    longint sx, sy;          //sign-extended to 64 bits
    longint unsigned ux, uy; //zero-extended to 64 bits
    logic [63:0] wide;
    int sh;
    sx = longint'($signed(x));
    sy = longint'($signed(y));
    ux = {32'b0, x};
    uy = {32'b0, y};
    sh = int'(y[4:0]);
    case (o)
      ALU_ADD:  wide = ux + uy;
      ALU_SUB:  wide = ux - uy;
      ALU_SLT:  wide = (sx < sy) ? 64'd1 : 64'd0;
      ALU_SLTU: wide = (ux < uy) ? 64'd1 : 64'd0;
      ALU_XOR:  wide = ux ^ uy;
      ALU_OR:   wide = ux | uy;
      ALU_AND:  wide = ux & uy;
      ALU_SLL:  wide = ux << sh;
      ALU_SRL:  wide = ux >> sh;
      ALU_SRA:  wide = {{32{x[31]}}, x} >> sh; //explicit sign-fill, no >>>
      default:  wide = 64'd0;
    endcase
    return wide[XLEN-1:0];
  endfunction

  function automatic int op_index(logic [ALU_OP_W-1:0] o);
    for (int i = 0; i < 10; i++) if (ops[i] == o) return i;
    return -1;
  endfunction

  task automatic check(logic [XLEN-1:0] x, logic [XLEN-1:0] y, logic [ALU_OP_W-1:0] o,
                       string phase);
    logic [XLEN-1:0] expected;
    a  = x;
    b  = y;
    op = o;
    #1;
    expected = model(x, y, o);
    checks++;
    hits[op_index(o)]++;
    if (result !== expected) begin
      errors++;
      if (errors <= 20)
        $display("FAIL [%s] %-4s a=%h b=%h  got=%h expected=%h",
                 phase, op_name(o), x, y, result, expected);
    end
  endtask

  initial begin
    //phase 1: every op against every pair of corner values
    foreach (ops[i])
      foreach (corners[j])
        foreach (corners[k])
          check(corners[j], corners[k], ops[i], "directed");

    //phase 2: randomized, with corner-biased operands
    for (int n = 0; n < NUM_RANDOM; n++) begin
      logic [XLEN-1:0] x, y;
      x = ($urandom_range(2) == 0) ? corners[$urandom_range(11)] : $urandom;
      y = ($urandom_range(2) == 0) ? corners[$urandom_range(11)] : $urandom;
      check(x, y, ops[$urandom_range(9)], "random");
    end

    //phase 3: report
    $display("");
    $display("tb_alu: per-op vector count");
    foreach (ops[i]) $display("  %-4s %6d", op_name(ops[i]), hits[i]);
    $display("");
    if (errors == 0) begin
      $display("tb_alu: PASS  (%0d checks)", checks);
      $finish;
    end else begin
      $display("tb_alu: FAIL  (%0d of %0d checks failed - first 20 shown above)",
               errors, checks);
      $fatal(1);
    end
  end

endmodule
