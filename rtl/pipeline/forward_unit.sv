//forward_unit - EX-stage operand bypass select
//
//an instruction in EX may need a register that an
//older instruction (still in MEM or WB) hasn't
//written yet. this picks where each operand comes
//from: the register file, or straight from the
//older instruction's result


module forward_unit
  import rv32i_pkg::*;
(
  input  logic [REG_ADDR_W-1:0] id_ex_rs1_i,
  input  logic [REG_ADDR_W-1:0] id_ex_rs2_i,
  input  logic [REG_ADDR_W-1:0] ex_mem_rd_i,
  input  logic                  ex_mem_reg_we_i,
  input  logic [REG_ADDR_W-1:0] mem_wb_rd_i,
  input  logic                  mem_wb_reg_we_i,
  output logic [FWD_SEL_W-1:0]  fwd_a_o,
  output logic [FWD_SEL_W-1:0]  fwd_b_o
);

  //section 1: who can forward
  //a stage forwards only if it will really write
  //a register, and never for x0
  logic ex_mem_writes;
  logic mem_wb_writes;
  assign ex_mem_writes = ex_mem_reg_we_i
                      && (ex_mem_rd_i != REG_ZERO);
  assign mem_wb_writes = mem_wb_reg_we_i
                      && (mem_wb_rd_i != REG_ZERO);

  //section 2: operand A (rs1)
  //EX/MEM is checked first: if both stages write
  //the register, EX/MEM is the newer value
  always_comb begin
    fwd_a_o = FWD_NONE;
    if (ex_mem_writes
        && (ex_mem_rd_i == id_ex_rs1_i)) begin
      fwd_a_o = FWD_EX_MEM;
    end else if (mem_wb_writes
        && (mem_wb_rd_i == id_ex_rs1_i)) begin
      fwd_a_o = FWD_MEM_WB;
    end
  end

  //section 3: operand B (rs2)
  //the same rules, checked against rs2
  always_comb begin
    fwd_b_o = FWD_NONE;
    if (ex_mem_writes
        && (ex_mem_rd_i == id_ex_rs2_i)) begin
      fwd_b_o = FWD_EX_MEM;
    end else if (mem_wb_writes
        && (mem_wb_rd_i == id_ex_rs2_i)) begin
      fwd_b_o = FWD_MEM_WB;
    end
  end

endmodule
