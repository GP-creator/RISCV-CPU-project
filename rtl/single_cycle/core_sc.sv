//core_sc - single-cycle RV32I core
//
//every instruction is fetched, decoded, executed,
//and written back in one clock cycle. memories are
//read combinationally, the register file and data
//memory write on the rising edge. halts on ECALL,
//EBREAK, an illegal instruction or a misaligned
//load/store, and reports every retired
//instruction on trace_o


module core_sc
  import rv32i_pkg::*;
#(
  parameter logic [XLEN-1:0] RESET_PC = 32'h8000_0000
) (
  input  logic            clk_i,
  input  logic            rst_ni,
  output logic [XLEN-1:0] imem_addr_o,
  input  logic [31:0]     imem_rdata_i,
  output logic [XLEN-1:0] dmem_addr_o,
  output logic [XLEN-1:0] dmem_wdata_o,
  output logic [3:0]      dmem_wmask_o,
  input  logic [XLEN-1:0] dmem_rdata_i,
  output logic            halt_o,
  output trace_t          trace_o
);

  //section 1: running or not
  //the core does nothing while in reset or once
  //it has halted, "active" gates every write
  logic halted;
  logic active;
  assign active = rst_ni && !halted;

  //section 2: fetch
  logic [XLEN-1:0] pc;
  logic [XLEN-1:0] pc_next;
  logic [XLEN-1:0] pc_plus4;
  logic [31:0]     instr;

  always_ff @(posedge clk_i or negedge rst_ni) begin
    if (!rst_ni) begin
      pc <= RESET_PC;
    end else if (active) begin
      pc <= pc_next;
    end
  end

  assign pc_plus4    = pc + 32'd4;
  assign imem_addr_o = pc;
  assign instr       = imem_rdata_i;

  //section 3: decode
  //ctrl.rs1_used/rs2_used are for the pipeline's
  //hazard unit, a single-cycle core has no hazards
  /* verilator lint_off UNUSEDSIGNAL */
  ctrl_t                 ctrl;
  /* verilator lint_on UNUSEDSIGNAL */
  logic [REG_ADDR_W-1:0] rd;
  logic [REG_ADDR_W-1:0] rs1;
  logic [REG_ADDR_W-1:0] rs2;
  logic [2:0]            funct3;
  logic [XLEN-1:0]       rs1_data;
  logic [XLEN-1:0]       rs2_data;
  logic [XLEN-1:0]       imm;

  assign rd     = instr[11:7];
  assign funct3 = instr[14:12];
  assign rs1    = instr[19:15];
  assign rs2    = instr[24:20];

  decoder u_decoder (
    .instr_i (instr),
    .ctrl_o  (ctrl)
  );

  imm_gen u_imm_gen (
    .instr_i   (instr),
    .imm_sel_i (ctrl.imm_sel),
    .imm_o     (imm)
  );

  //written further down, in section 7
  logic            rf_we;
  logic [XLEN-1:0] wb_data;

  regfile #(.WRITE_FIRST(1'b0)) u_regfile (
    .clk_i      (clk_i),
    .rs1_addr_i (rs1),
    .rs2_addr_i (rs2),
    .rs1_data_o (rs1_data),
    .rs2_data_o (rs2_data),
    .we_i       (rf_we),
    .rd_addr_i  (rd),
    .rd_data_i  (wb_data)
  );

  //section 4: execute
  logic [XLEN-1:0] op_a;
  logic [XLEN-1:0] op_b;
  logic [XLEN-1:0] alu_result;
  logic            branch_cond;

  always_comb begin
    unique case (ctrl.op_a_sel)
      OP_A_RS1:  op_a = rs1_data;
      OP_A_PC:   op_a = pc;
      OP_A_ZERO: op_a = '0;
      default:   op_a = '0;
    endcase
  end

  always_comb begin
    if (ctrl.op_b_sel == OP_B_IMM) begin
      op_b = imm;
    end else begin
      op_b = rs2_data;
    end
  end

  alu u_alu (
    .a_i      (op_a),
    .b_i      (op_b),
    .op_i     (ctrl.alu_op),
    .result_o (alu_result)
  );

  branch_unit u_branch_unit (
    .rs1_i    (rs1_data),
    .rs2_i    (rs2_data),
    .funct3_i (funct3),
    .take_o   (branch_cond)
  );

  //section 5: next PC
  //the ALU computed the target: pc + imm for JAL
  //and branches, rs1 + imm for JALR
  always_comb begin
    pc_next = pc_plus4;
    if (ctrl.is_jalr) begin
      pc_next = {alu_result[XLEN-1:1], 1'b0};
    end else if (ctrl.is_jal) begin
      pc_next = alu_result;
    end else if (ctrl.is_branch && branch_cond) begin
      pc_next = alu_result;
    end
  end

  //section 6: memory
  logic [XLEN-1:0] load_data;
  logic [3:0]      lsu_wmask;
  logic            misaligned;
  logic            fault;

  lsu u_lsu (
    .addr_i       (alu_result),
    .store_data_i (rs2_data),
    .funct3_i     (funct3),
    .is_load_i    (ctrl.mem_re),
    .is_store_i   (ctrl.mem_we),
    .mem_addr_o   (dmem_addr_o),
    .mem_wdata_o  (dmem_wdata_o),
    .mem_wmask_o  (lsu_wmask),
    .mem_rdata_i  (dmem_rdata_i),
    .load_data_o  (load_data),
    .misaligned_o (misaligned)
  );

  //a faulting instruction must not change state
  logic commit;
  assign fault  = ctrl.illegal || misaligned;
  assign commit = active && !fault;

  always_comb begin
    if (commit) begin
      dmem_wmask_o = lsu_wmask;
    end else begin
      dmem_wmask_o = 4'b0000;
    end
  end

  //section 7: writeback
  always_comb begin
    unique case (ctrl.wb_sel)
      WB_ALU:  wb_data = alu_result;
      WB_MEM:  wb_data = load_data;
      WB_PC4:  wb_data = pc_plus4;
      default: wb_data = '0;
    endcase
  end

  assign rf_we = commit && ctrl.reg_we;

  //section 8: halt
  //ECALL/EBREAK or a fault retires, then the core
  //stops for good (until the next reset)
  logic stop_now;
  assign stop_now = active && (ctrl.halt || fault);

  always_ff @(posedge clk_i or negedge rst_ni) begin
    if (!rst_ni) begin
      halted <= 1'b0;
    end else if (stop_now) begin
      halted <= 1'b1;
    end
  end

  assign halt_o = halted;

  //section 9: retirement trace
  //one record per cycle while active, fields stay
  //zero when the instruction doesn't use them
  always_comb begin
    trace_o       = '0;
    trace_o.valid = active;
    trace_o.pc    = pc;
    trace_o.insn  = instr;
    if (rf_we && (rd != REG_ZERO)) begin
      trace_o.rd       = rd;
      trace_o.rd_wdata = wb_data;
    end
    if ((ctrl.mem_re || ctrl.mem_we) && !fault) begin
      trace_o.mem_addr = alu_result;
    end
    if (ctrl.mem_we && !fault) begin
      trace_o.mem_wdata = dmem_wdata_o;
      trace_o.mem_wmask = dmem_wmask_o;
    end
  end

endmodule
