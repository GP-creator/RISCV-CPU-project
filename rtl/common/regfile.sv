//regfile - RV32I integer register file
//32 x 32-bit registers: 2 combinational reads, 1
//write on the rising edge, x0 reads zero, no reset.
//WRITE_FIRST = 1 bypasses a same-cycle write to a
//read port (pipeline: on, single-cycle core: off)


module regfile
  import rv32i_pkg::*;
#(
  parameter bit WRITE_FIRST = 1'b0  //bypass on/off
) (
  input  logic                  clk_i,
  input  logic [REG_ADDR_W-1:0] rs1_addr_i,
  input  logic [REG_ADDR_W-1:0] rs2_addr_i,
  output logic [XLEN-1:0]       rs1_data_o,
  output logic [XLEN-1:0]       rs2_data_o,
  input  logic                  we_i,
  input  logic [REG_ADDR_W-1:0] rd_addr_i,
  input  logic [XLEN-1:0]       rd_data_i
);

  //section 1: storage
  //32 entries so the address indexes directly.
  //entry 0 is never written and never read out
  logic [XLEN-1:0] regs [32];

  //section 2: write port
  //one write per rising edge, never to x0.
  //<= because this is a clocked register
  always_ff @(posedge clk_i) begin

    if (we_i && (rd_addr_i != REG_ZERO)) begin
      regs[rd_addr_i] <= rd_data_i;
    end
  end

  //section 3: read ports
  //combinational: no clock. address 0 is forced
  //to zero, which is what hardwires x0
  logic [XLEN-1:0] rs1_stored;
  logic [XLEN-1:0] rs2_stored;
  always_comb begin
    if (rs1_addr_i == REG_ZERO) begin
      rs1_stored = '0;
    end else begin
      rs1_stored = regs[rs1_addr_i];
    end
  end

  always_comb begin
    if (rs2_addr_i == REG_ZERO) begin
      rs2_stored = '0;
    end else begin
      rs2_stored = regs[rs2_addr_i];
    end
  end

  //section 4: WRITE_FIRST bypass
  //a same-cycle write to the register being read
  //goes straight to the read port. never for x0


  logic rs1_bypass;
  logic rs2_bypass;

  assign rs1_bypass = WRITE_FIRST && we_i
                   && (rd_addr_i == rs1_addr_i)
                   && (rd_addr_i != REG_ZERO);


  assign rs2_bypass = WRITE_FIRST && we_i
                   && (rd_addr_i == rs2_addr_i)
                   && (rd_addr_i != REG_ZERO);

  always_comb begin
    if (rs1_bypass) begin
      rs1_data_o = rd_data_i;
    end else begin
      rs1_data_o = rs1_stored;
    end
  end

  always_comb begin
    if (rs2_bypass) begin
      rs2_data_o = rd_data_i;
    end else begin
      rs2_data_o = rs2_stored;
    end
  end

endmodule
