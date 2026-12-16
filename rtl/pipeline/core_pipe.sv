//core_pipe - five-stage pipelined RV32I core
//
//IF -> ID -> EX -> MEM -> WB, one instruction per
//stage. same ports and trace as core_sc, so the
//same SoC and the same tests run on both.
//forwarding covers most data hazards, a load
//followed by a user stalls one cycle, branches
//are predicted not-taken and resolved in EX
//(2-cycle penalty when taken)


module core_pipe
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

  //section 1: pipeline registers
  //each carries valid (0 = bubble), the pc and
  //the instruction (for the trace), plus what
  //later stages still need
  typedef struct packed {
    logic                  valid;
    logic [XLEN-1:0]       pc;
    logic [31:0]           insn;
  } if_id_t;

  typedef struct packed {
    logic                  valid;
    logic [XLEN-1:0]       pc;
    logic [31:0]           insn;
    ctrl_t                 ctrl;
    logic [REG_ADDR_W-1:0] rs1;
    logic [REG_ADDR_W-1:0] rs2;
    logic [REG_ADDR_W-1:0] rd;
    logic [XLEN-1:0]       rs1_data;
    logic [XLEN-1:0]       rs2_data;
    logic [XLEN-1:0]       imm;
  } id_ex_t;

  typedef struct packed {
    logic                  valid;
    logic [XLEN-1:0]       pc;
    logic [31:0]           insn;
    ctrl_t                 ctrl;
    logic [REG_ADDR_W-1:0] rd;
    logic [XLEN-1:0]       result;     //ALU or pc+4
    logic [XLEN-1:0]       store_data;
  } ex_mem_t;

  typedef struct packed {
    logic                  valid;
    logic [XLEN-1:0]       pc;
    logic [31:0]           insn;
    logic                  reg_we;
    logic [REG_ADDR_W-1:0] rd;
    logic [XLEN-1:0]       wb_data;
    logic [XLEN-1:0]       mem_addr;
    logic [XLEN-1:0]       mem_wdata;
    logic [3:0]            mem_wmask;
    logic                  stop;       //halt after
  } mem_wb_t;

  if_id_t  if_id;
  if_id_t  if_id_next;
  id_ex_t  id_ex;
  id_ex_t  id_ex_next;
  ex_mem_t ex_mem;
  ex_mem_t ex_mem_next;
  mem_wb_t mem_wb;
  mem_wb_t mem_wb_next;

  //signals that cross stages
  logic            pc_stall;
  logic            if_id_stall;
  logic            id_ex_flush;
  logic            if_id_flush;
  logic            redirect;
  logic [XLEN-1:0] redirect_pc;
  logic            stopping;  //halting instr in MEM
  logic            stopped;   //younger work is gone
  logic            halted;    //it has retired

  //section 2: IF (fetch)
  logic [XLEN-1:0] pc;
  logic [XLEN-1:0] pc_plus4;
  assign pc_plus4    = pc + 32'd4;
  assign imem_addr_o = pc;

  always_comb begin
    if_id_next       = '0;
    if_id_next.valid = 1'b1;
    if_id_next.pc    = pc;
    if_id_next.insn  = imem_rdata_i;
  end

  //section 3: ID (decode)
  ctrl_t                 id_ctrl;
  logic [REG_ADDR_W-1:0] id_rs1;
  logic [REG_ADDR_W-1:0] id_rs2;
  logic [REG_ADDR_W-1:0] id_rd;
  logic [XLEN-1:0]       id_rs1_data;
  logic [XLEN-1:0]       id_rs2_data;
  logic [XLEN-1:0]       id_imm;
  logic                  rf_we;

  assign id_rd  = if_id.insn[11:7];
  assign id_rs1 = if_id.insn[19:15];
  assign id_rs2 = if_id.insn[24:20];

  decoder u_decoder (
    .instr_i (if_id.insn),
    .ctrl_o  (id_ctrl)
  );

  imm_gen u_imm_gen (
    .instr_i   (if_id.insn),
    .imm_sel_i (id_ctrl.imm_sel),
    .imm_o     (id_imm)
  );

  //WB writes while ID reads: WRITE_FIRST hands
  //the new value straight over in the same cycle
  regfile #(.WRITE_FIRST(1'b1)) u_regfile (
    .clk_i      (clk_i),
    .rs1_addr_i (id_rs1),
    .rs2_addr_i (id_rs2),
    .rs1_data_o (id_rs1_data),
    .rs2_data_o (id_rs2_data),
    .we_i       (rf_we),
    .rd_addr_i  (mem_wb.rd),
    .rd_data_i  (mem_wb.wb_data)
  );

  hazard_unit u_hazard_unit (
    .if_id_rs1_i      (id_rs1),
    .if_id_rs2_i      (id_rs2),
    .if_id_rs1_used_i (if_id.valid
                       && id_ctrl.rs1_used),
    .if_id_rs2_used_i (if_id.valid
                       && id_ctrl.rs2_used),
    .id_ex_rd_i       (id_ex.rd),
    .id_ex_mem_re_i   (id_ex.valid
                       && id_ex.ctrl.mem_re),
    .redirect_i       (redirect),
    .pc_stall_o       (pc_stall),
    .if_id_stall_o    (if_id_stall),
    .id_ex_flush_o    (id_ex_flush),
    .if_id_flush_o    (if_id_flush)
  );

  always_comb begin
    id_ex_next          = '0;
    id_ex_next.valid    = if_id.valid;
    id_ex_next.pc       = if_id.pc;
    id_ex_next.insn     = if_id.insn;
    id_ex_next.ctrl     = id_ctrl;
    id_ex_next.rs1      = id_rs1;
    id_ex_next.rs2      = id_rs2;
    id_ex_next.rd       = id_rd;
    id_ex_next.rs1_data = id_rs1_data;
    id_ex_next.rs2_data = id_rs2_data;
    id_ex_next.imm      = id_imm;
  end

  //section 4: EX, forwarding
  //a load's data doesn't exist yet while it sits
  //in EX/MEM, so loads never forward from there
  //(the hazard unit stalls anyone who needs it)
  logic                 ex_mem_fwd_we;
  logic                 mem_wb_fwd_we;
  logic [FWD_SEL_W-1:0] fwd_a;
  logic [FWD_SEL_W-1:0] fwd_b;
  logic [XLEN-1:0]      ex_rs1;
  logic [XLEN-1:0]      ex_rs2;

  assign ex_mem_fwd_we = ex_mem.valid
                      && ex_mem.ctrl.reg_we
                      && !ex_mem.ctrl.mem_re;
  assign mem_wb_fwd_we = mem_wb.valid
                      && mem_wb.reg_we;

  forward_unit u_forward_unit (
    .id_ex_rs1_i     (id_ex.rs1),
    .id_ex_rs2_i     (id_ex.rs2),
    .ex_mem_rd_i     (ex_mem.rd),
    .ex_mem_reg_we_i (ex_mem_fwd_we),
    .mem_wb_rd_i     (mem_wb.rd),
    .mem_wb_reg_we_i (mem_wb_fwd_we),
    .fwd_a_o         (fwd_a),
    .fwd_b_o         (fwd_b)
  );

  always_comb begin
    unique case (fwd_a)
      FWD_EX_MEM: ex_rs1 = ex_mem.result;
      FWD_MEM_WB: ex_rs1 = mem_wb.wb_data;
      default:    ex_rs1 = id_ex.rs1_data;
    endcase
  end

  always_comb begin
    unique case (fwd_b)
      FWD_EX_MEM: ex_rs2 = ex_mem.result;
      FWD_MEM_WB: ex_rs2 = mem_wb.wb_data;
      default:    ex_rs2 = id_ex.rs2_data;
    endcase
  end

  //section 5: EX, execute and branch
  logic [XLEN-1:0] op_a;
  logic [XLEN-1:0] op_b;
  logic [XLEN-1:0] alu_result;
  logic [XLEN-1:0] ex_pc_plus4;
  logic            branch_cond;

  always_comb begin
    unique case (id_ex.ctrl.op_a_sel)
      OP_A_RS1:  op_a = ex_rs1;
      OP_A_PC:   op_a = id_ex.pc;
      OP_A_ZERO: op_a = '0;
      default:   op_a = '0;
    endcase
  end

  always_comb begin
    if (id_ex.ctrl.op_b_sel == OP_B_IMM) begin
      op_b = id_ex.imm;
    end else begin
      op_b = ex_rs2;
    end
  end

  alu u_alu (
    .a_i      (op_a),
    .b_i      (op_b),
    .op_i     (id_ex.ctrl.alu_op),
    .result_o (alu_result)
  );

  branch_unit u_branch_unit (
    .rs1_i    (ex_rs1),
    .rs2_i    (ex_rs2),
    .funct3_i (id_ex.insn[14:12]),
    .take_o   (branch_cond)
  );

  assign ex_pc_plus4 = id_ex.pc + 32'd4;

  //predicted not-taken: anything that jumps is a
  //redirect, and the 2 younger instrs get flushed
  assign redirect = id_ex.valid
                 && (id_ex.ctrl.is_jal
                  || id_ex.ctrl.is_jalr
                  || (id_ex.ctrl.is_branch
                      && branch_cond));

  always_comb begin
    if (id_ex.ctrl.is_jalr) begin
      redirect_pc = {alu_result[XLEN-1:1], 1'b0};
    end else begin
      redirect_pc = alu_result;
    end
  end

  always_comb begin
    ex_mem_next            = '0;
    ex_mem_next.valid      = id_ex.valid;
    ex_mem_next.pc         = id_ex.pc;
    ex_mem_next.insn       = id_ex.insn;
    ex_mem_next.ctrl       = id_ex.ctrl;
    ex_mem_next.rd         = id_ex.rd;
    ex_mem_next.store_data = ex_rs2;
    if (id_ex.ctrl.wb_sel == WB_PC4) begin
      ex_mem_next.result = ex_pc_plus4;
    end else begin
      ex_mem_next.result = alu_result;
    end
  end

  //section 6: MEM
  logic [XLEN-1:0] load_data;
  logic [3:0]      lsu_wmask;
  logic            misaligned;
  logic            mem_fault;
  logic            mem_commit;

  lsu u_lsu (
    .addr_i       (ex_mem.result),
    .store_data_i (ex_mem.store_data),
    .funct3_i     (ex_mem.insn[14:12]),
    .is_load_i    (ex_mem.ctrl.mem_re),
    .is_store_i   (ex_mem.ctrl.mem_we),
    .mem_addr_o   (dmem_addr_o),
    .mem_wdata_o  (dmem_wdata_o),
    .mem_wmask_o  (lsu_wmask),
    .mem_rdata_i  (dmem_rdata_i),
    .load_data_o  (load_data),
    .misaligned_o (misaligned)
  );

  //a faulting instruction changes no state
  assign mem_fault  = ex_mem.ctrl.illegal
                   || misaligned;
  assign mem_commit = ex_mem.valid && !mem_fault;

  always_comb begin
    if (mem_commit) begin
      dmem_wmask_o = lsu_wmask;
    end else begin
      dmem_wmask_o = 4'b0000;
    end
  end

  //ECALL/EBREAK or a fault: everything behind
  //it is squashed at this clock edge
  assign stopping = ex_mem.valid
                 && (ex_mem.ctrl.halt || mem_fault);

  always_comb begin
    mem_wb_next        = '0;
    mem_wb_next.valid  = ex_mem.valid;
    mem_wb_next.pc     = ex_mem.pc;
    mem_wb_next.insn   = ex_mem.insn;
    mem_wb_next.reg_we = mem_commit
                      && ex_mem.ctrl.reg_we;
    mem_wb_next.rd     = ex_mem.rd;
    mem_wb_next.stop   = stopping;
    if (ex_mem.ctrl.mem_re) begin
      mem_wb_next.wb_data = load_data;
    end else begin
      mem_wb_next.wb_data = ex_mem.result;
    end
    if (mem_commit && (ex_mem.ctrl.mem_re
                    || ex_mem.ctrl.mem_we)) begin
      mem_wb_next.mem_addr = ex_mem.result;
    end
    if (mem_commit && ex_mem.ctrl.mem_we) begin
      mem_wb_next.mem_wdata = dmem_wdata_o;
      mem_wb_next.mem_wmask = dmem_wmask_o;
    end
  end

  //section 7: WB and the trace
  assign rf_we  = mem_wb.valid && mem_wb.reg_we;
  assign halt_o = halted;

  always_comb begin
    trace_o           = '0;
    trace_o.valid     = mem_wb.valid;
    trace_o.pc        = mem_wb.pc;
    trace_o.insn      = mem_wb.insn;
    trace_o.mem_addr  = mem_wb.mem_addr;
    trace_o.mem_wdata = mem_wb.mem_wdata;
    trace_o.mem_wmask = mem_wb.mem_wmask;
    if (rf_we && (mem_wb.rd != REG_ZERO)) begin
      trace_o.rd       = mem_wb.rd;
      trace_o.rd_wdata = mem_wb.wb_data;
    end
  end

  //section 8: the clock edge
  //stall = keep the old value, flush = load a
  //bubble ('0). once stopping, nothing new enters
  logic squash;
  assign squash = stopping || stopped;

  always_ff @(posedge clk_i or negedge rst_ni) begin
    if (!rst_ni) begin
      pc      <= RESET_PC;
      if_id   <= '0;
      id_ex   <= '0;
      ex_mem  <= '0;
      mem_wb  <= '0;
      stopped <= 1'b0;
      halted  <= 1'b0;
    end else begin
      //PC: redirect beats stall beats pc + 4
      if (!squash) begin
        if (redirect) begin
          pc <= redirect_pc;
        end else if (!pc_stall) begin
          pc <= pc_plus4;
        end
      end

      //IF/ID
      if (squash || if_id_flush) begin
        if_id <= '0;
      end else if (!if_id_stall) begin
        if_id <= if_id_next;
      end

      //ID/EX
      if (squash || id_ex_flush) begin
        id_ex <= '0;
      end else begin
        id_ex <= id_ex_next;
      end

      //EX/MEM
      if (squash) begin
        ex_mem <= '0;
      end else begin
        ex_mem <= ex_mem_next;
      end

      //MEM/WB: the halting instr still retires
      mem_wb <= mem_wb_next;

      if (stopping) begin
        stopped <= 1'b1;
      end
      if (mem_wb.valid && mem_wb.stop) begin
        halted <= 1'b1;
      end
    end
  end

endmodule
