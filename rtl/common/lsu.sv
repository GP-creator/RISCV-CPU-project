//lsu - RV32I load/store unit
//
//sits between the core and a 32-bit word memory.
//stores: picks the byte lanes and lines the data
//up with them. loads: pulls the right byte or half
//out of the word and sign- or zero-extends it.
//purely combinational. memory is little-endian


module lsu
  import rv32i_pkg::*;
(
  input  logic [XLEN-1:0] addr_i,
  input  logic [XLEN-1:0] store_data_i,
  input  logic [2:0]      funct3_i,
  input  logic            is_load_i,
  input  logic            is_store_i,
  output logic [XLEN-1:0] mem_addr_o,
  output logic [XLEN-1:0] mem_wdata_o,
  output logic [3:0]      mem_wmask_o,
  input  logic [XLEN-1:0] mem_rdata_i,
  output logic [XLEN-1:0] load_data_o,
  output logic            misaligned_o
);

  //funct3[1:0] is the access size for loads and
  //stores alike, funct3[2] means "zero-extend"
  localparam logic [1:0] SZ_BYTE = 2'b00;
  localparam logic [1:0] SZ_HALF = 2'b01;
  localparam logic [1:0] SZ_WORD = 2'b10;

  //section 1: address, size, alignment
  logic [1:0] offset;
  logic [1:0] size;
  assign offset = addr_i[1:0];
  assign size   = funct3_i[1:0];

  //memory only sees whole words
  assign mem_addr_o = {addr_i[XLEN-1:2], 2'b00};

  always_comb begin
    misaligned_o = 1'b0;
    if (is_load_i || is_store_i) begin
      if (size == SZ_HALF) begin
        misaligned_o = offset[0];
      end else if (size == SZ_WORD) begin
        misaligned_o = (offset != 2'b00);
      end
    end
  end

  //section 2: store byte mask
  //one bit per byte lane to write, none unless
  //this is a store
  always_comb begin
    mem_wmask_o = 4'b0000;
    if (is_store_i) begin
      unique case (size)
        SZ_BYTE: mem_wmask_o = 4'b0001 << offset;
        SZ_HALF: mem_wmask_o = 4'b0011 << offset;
        SZ_WORD: mem_wmask_o = 4'b1111;
        default: mem_wmask_o = 4'b0000;
      endcase
    end
  end

  //section 3: store data lanes
  //copy the byte (or half) into every lane, the
  //mask decides which copy actually gets written
  always_comb begin
    unique case (size)
      SZ_BYTE: mem_wdata_o = {4{store_data_i[7:0]}};
      SZ_HALF: mem_wdata_o = {2{store_data_i[15:0]}};
      default: mem_wdata_o = store_data_i;
    endcase
  end

  //section 4: load extraction
  //pick the byte or half at the offset...
  logic [7:0]  load_byte;
  logic [15:0] load_half;
  always_comb begin
    unique case (offset)
      2'd0: load_byte = mem_rdata_i[7:0];
      2'd1: load_byte = mem_rdata_i[15:8];
      2'd2: load_byte = mem_rdata_i[23:16];
      2'd3: load_byte = mem_rdata_i[31:24];
    endcase
  end
  always_comb begin
    if (offset[1]) begin
      load_half = mem_rdata_i[31:16];
    end else begin
      load_half = mem_rdata_i[15:0];
    end
  end

  //...then extend it to 32 bits
  logic [XLEN-1:0] byte_ext;
  logic [XLEN-1:0] half_ext;
  always_comb begin
    if (funct3_i[2]) begin
      byte_ext = {24'b0, load_byte};
      half_ext = {16'b0, load_half};
    end else begin
      byte_ext = {{24{load_byte[7]}}, load_byte};
      half_ext = {{16{load_half[15]}}, load_half};
    end
  end

  always_comb begin
    unique case (size)
      SZ_BYTE: load_data_o = byte_ext;
      SZ_HALF: load_data_o = half_ext;
      default: load_data_o = mem_rdata_i;
    endcase
  end

endmodule
