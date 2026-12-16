//hazard_unit - pipeline stalls and flushes
//
//two jobs. load-use: an instruction in ID needs a
//load's result that won't exist until the end of
//MEM, so hold it one cycle and send a bubble down.
//redirect: a taken branch or jump resolved in EX
//means the two instructions behind it are on the
//wrong path, so throw them away


module hazard_unit
  import rv32i_pkg::*;
(
  input  logic [REG_ADDR_W-1:0] if_id_rs1_i,
  input  logic [REG_ADDR_W-1:0] if_id_rs2_i,
  input  logic                  if_id_rs1_used_i,
  input  logic                  if_id_rs2_used_i,
  input  logic [REG_ADDR_W-1:0] id_ex_rd_i,
  input  logic                  id_ex_mem_re_i,
  input  logic                  redirect_i,
  output logic                  pc_stall_o,
  output logic                  if_id_stall_o,
  output logic                  id_ex_flush_o,
  output logic                  if_id_flush_o
);

  //section 1: detect load-use
  //the instruction in EX is a load, it writes a
  //real register, and the instruction in ID
  //actually reads that register
  logic rs1_match;
  logic rs2_match;
  logic load_use;
  assign rs1_match = if_id_rs1_used_i
                  && (if_id_rs1_i == id_ex_rd_i);
  assign rs2_match = if_id_rs2_used_i
                  && (if_id_rs2_i == id_ex_rd_i);
  assign load_use  = id_ex_mem_re_i
                  && (id_ex_rd_i != REG_ZERO)
                  && (rs1_match || rs2_match);

  //section 2: decide
  //redirect wins over load-use: if a branch in EX
  //is taken, the instruction stalled in ID is on
  //the wrong path, so flush it instead of holding
  always_comb begin
    pc_stall_o    = 1'b0;
    if_id_stall_o = 1'b0;
    id_ex_flush_o = 1'b0;
    if_id_flush_o = 1'b0;
    if (redirect_i) begin
      if_id_flush_o = 1'b1;
      id_ex_flush_o = 1'b1;
    end else if (load_use) begin
      pc_stall_o    = 1'b1;
      if_id_stall_o = 1'b1;
      id_ex_flush_o = 1'b1;
    end
  end

endmodule
