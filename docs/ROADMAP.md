# Roadmap

The project is built in 24 stages. Each stage is a self-contained increment that builds,
passes its own tests, and lints clean before it is pushed. Nothing half-finished lands on
`main`.

## Phase 0 — Foundation

- [x] **Stage 0** — Environment. Verilator 5.x, GTKWave, Python 3, pytest, make, git; `--binary` mode confirmed working.
- [x] **Stage 1** — Repo bootstrap. Directory tree, `.gitignore`, `.gitattributes`, MIT `LICENSE`, README stub, this roadmap, Makefile skeleton.
- [ ] **Stage 2** — Shared constants package. `rtl/common/rv32i_pkg.sv` — opcodes, ALU encodings, immediate format and mux selectors, funct3 constants.

## Phase 1 — Leaf modules, each verified in isolation

Nothing in this phase knows what a CPU is. Every module is small, has a dedicated
testbench, and is signed off before the next one starts.

- [ ] **Stage 3** — ALU. `rtl/common/alu.sv` — all ten operations, directed vectors plus a randomized self-check against a reference model.
- [ ] **Stage 4** — Register file. `rtl/common/regfile.sv` — 32×32, dual read ports, `x0` hardwired, optional `WRITE_FIRST` bypass.
- [ ] **Stage 5** — Immediate generator. `rtl/common/imm_gen.sv` — all five formats including the B and J bit scrambles.
- [ ] **Stage 6** — Branch unit. `rtl/common/branch_unit.sv` — six conditions, signed vs unsigned boundaries.
- [ ] **Stage 7** — Load/store unit. `rtl/common/lsu.sv` — byte enables, store lane shifting, sub-word load extraction.
- [ ] **Stage 8** — Decoder. `rtl/common/decoder.sv` — full control bundle, illegal instruction detection.

## Phase 2 — Assembler and memory

- [ ] **Stage 9** — Assembler. `tools/rvasm.py` — two-pass, all 37 instructions, pseudo-ops, labels, directives; emits `$readmemh` hex plus a listing.
- [ ] **Stage 10** — Memory and SoC bus. `rtl/common/memory.sv`, `rtl/common/mmio.sv`, `rtl/soc/soc.sv` — unified RAM, UART/HALT/counter registers, address decode.

## Phase 3 — Single-cycle core

- [ ] **Stage 11** — Single-cycle core. `rtl/single_cycle/core_sc.sv` — datapath, PC logic, trace port.
- [ ] **Stage 12** — ISA test suite. One self-checking program per instruction, 37 files, plus `tools/run_tests.py` and `make test-sc`.
- [ ] **Stage 13** — Demo programs. Fibonacci, bubble sort, GCD, prime sieve, and "Hello, World!" over the UART.
- [ ] **Stage 14** — Trace and waveforms. Instruction retirement trace, `tools/rvdis.py`, VCD dumping, `make wave`. **Tag `v0.1.0`.**

## Phase 4 — Pipelined core

Built incrementally so the commit history shows the classic hazards appearing and being
solved one at a time.

- [ ] **Stage 15** — Pipeline skeleton. Five stages, same leaf modules, no hazard handling yet; failures recorded rather than hidden.
- [ ] **Stage 16** — Forwarding. `rtl/pipeline/forward_unit.sv` — EX/MEM and MEM/WB bypass with correct priority.
- [ ] **Stage 17** — Load-use hazard. `rtl/pipeline/hazard_unit.sv` — detect, stall, bubble.
- [ ] **Stage 18** — Control hazards. Predict not-taken, resolve in EX, flush on mispredict.
- [ ] **Stage 19** — Dual verification. Full suite against both cores, cycle and instret counters, CPI reported per program.

## Phase 5 — Presentation

- [ ] **Stage 20** — Continuous integration. `.github/workflows/ci.yml` — lint and full suite on push and PR, status badge.
- [ ] **Stage 21** — Official compliance tests *(optional)*. Import `rv32ui-p-*` from riscv-software-src/riscv-tests.
- [ ] **Stage 22** — Documentation. Datapath and pipeline diagrams, ISA table, memory map, tool reference, waveform screenshots.
- [ ] **Stage 23** — Final polish. README rewrite, benchmark table, comment-style sweep, clean-clone verification. **Tag `v1.0.0`.**
