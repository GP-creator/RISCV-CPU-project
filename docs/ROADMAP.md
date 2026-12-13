# Roadmap

The project is built in stages. Each stage is a self-contained increment that builds,
passes its own tests, and lints clean before it is pushed. Nothing half-finished lands on
`main`.

Every stage carries an ownership tag, because the project is built with two different
working modes and the history should say honestly which was which:

| Tag | Meaning |
|-----|---------|
| **[H]** | Hand-written. I write every line of RTL. Agents review it, lint it, and verify it against an independently written testbench, but do not write the module. |
| **[P]** | Paired. I write the core logic; an agent writes scaffolding, flows, and glue around it. |
| **[A]** | Agent-built. Claude Code agents build it under my direction; I review every diff, and I have to be able to explain it before it merges. |

Testbenches for **[H]** modules are written by the `spec-tb-writer` agent from the spec and
the port list only, never from my RTL, the same separation a design and a DV team keep.

## Milestones

- **M1 — a core that runs real code:** stages 3–15. Single-cycle RV32I passing the official `rv32ui` tests in lockstep against Spike.
- **M2 — a verification environment:** stages 16–18 and 25. Random programs, functional coverage, CI, and agent-driven failure triage.
- **M3 — a pipeline:** stages 19–24. Five-stage core under the same regression, with CPI analysis.
- **M4 — measuring the verification itself:** stages 26–28. Coverage closure and a mutation campaign that reports how many injected bugs the environment catches.

## Phase 0 — Foundation

- [x] **Stage 0** — Environment. Verilator 5.x, GTKWave, Python 3, pytest, make, git; `--binary` mode confirmed working.
- [x] **Stage 1** — Repo bootstrap. Directory tree, `.gitignore`, `.gitattributes`, MIT `LICENSE`, README stub, this roadmap, Makefile skeleton.
- [x] **Stage 2** — Shared constants package. `rtl/common/rv32i_pkg.sv` — opcodes, ALU encodings, immediate format and mux selectors, funct3 constants.
- [x] **Stage 2.5** — Working setup. `CLAUDE.md`, agent and command definitions under `.claude/`, port contracts in `docs/contracts/`, verification plan, `make unit` flow, ALU skeleton and its testbench.

## Phase 1 — Leaf modules, each verified in isolation

Nothing in this phase knows what a CPU is. Every module is small, has a dedicated
testbench, and is signed off before the next one starts.

- [ ] **Stage 3 [H]** — ALU. `rtl/common/alu.sv` — all ten operations. Testbench: directed corners plus 20k randomized vectors against a reference model (already in `tb/unit/tb_alu.sv`).
- [ ] **Stage 4 [H]** — Register file. `rtl/common/regfile.sv` — 32×32, two read ports, one write port, `x0` hardwired, `WRITE_FIRST` bypass parameter.
- [ ] **Stage 5 [H]** — Immediate generator. `rtl/common/imm_gen.sv` — all five formats including the B and J bit scrambles.
- [ ] **Stage 6 [H]** — Branch unit. `rtl/common/branch_unit.sv` — six conditions, signed vs unsigned boundaries.
- [ ] **Stage 7 [H]** — Load/store unit. `rtl/common/lsu.sv` — byte enables, store lane shifting, sub-word load extraction, misalignment flag.
- [ ] **Stage 8 [H]** — Decoder. `rtl/common/decoder.sv` — full control bundle, illegal instruction detection.
- [ ] **Stage 9 [P]** — Formal on the leaves. `formal/` — SymbiYosys flow (agent); I write the properties: `x0` always reads zero, a write is visible on the next read, decoder never asserts two writeback sources, ALU matches a spec function for all inputs.

## Phase 2 — Software platform and golden model

- [ ] **Stage 10 [P]** — Bare-metal runtime. `sw/` — GNU toolchain (`-march=rv32i -mabi=ilp32`), linker script, `crt0.S` (written by hand: stack, `.bss` clear, call `main`, halt), Makefile rules that turn C or assembly into a `$readmemh` image plus a disassembly listing.
- [ ] **Stage 11 [A]** — Golden reference. Spike run in `--isa=rv32i --log-commits` mode with a `tohost` halt, and `tools/trace/` to normalize its log into the project's trace format (one line per retired instruction: pc, instruction, rd, rd value, memory address and data).
- [ ] **Stage 12 [P]** — Memory and SoC. `rtl/soc/` — unified RAM, MMIO block (UART TX, halt/`tohost`, cycle counter), address decode.

## Phase 3 — Single-cycle core

- [ ] **Stage 13 [H]** — Single-cycle core. `rtl/single_cycle/core_sc.sv` — datapath, PC logic, and a retirement trace port (a small RVFI-style bundle: valid, pc, insn, rd, rd_wdata, mem_addr, mem_wdata, mem_wmask).
- [ ] **Stage 14 [A]** — Co-simulation harness. `tools/cosim/` and `make cosim PROG=…` — run a program on the RTL and on Spike, compare traces instruction by instruction, stop at the first divergence and print the surrounding window from both sides.
- [ ] **Stage 15 [A]** — Compliance. Official `rv32ui-p-*` tests from riscv-software-src/riscv-tests built for this SoC, run through cosim. `make compliance`. **Tag `v0.1.0`.**

## Phase 4 — Verification environment

- [ ] **Stage 16 [A]** — Constrained-random instruction generator. `tools/rig/` — seeded and reproducible; weighted instruction mix; a register-pressure knob (fewer live registers means more data hazards); loop and branch templates that always terminate; loads and stores constrained to a data region. Every program is checked by cosim, so no expected values are hand-written.
- [ ] **Stage 17 [A]** — Functional coverage. `tools/cov/` — collected from the retirement trace against the coverage items in `docs/VERIFICATION_PLAN.md`; report lists holes explicitly.
- [ ] **Stage 18 [A]** — Regression and CI. `make regress N=…` runs seeds in parallel and writes a summary; `.github/workflows/` runs lint, unit, and compliance on every push and a few hundred random seeds nightly. Status badge in the README.

## Phase 5 — Pipelined core

Built incrementally so the commit history shows the classic hazards appearing and being
solved one at a time. The regression from Phase 4 runs against it from the first commit.

- [ ] **Stage 19 [H]** — Pipeline skeleton. `rtl/pipeline/core_pipe.sv` — five stages, same leaf modules, no hazard handling; regression failures recorded, not hidden.
- [ ] **Stage 20 [H]** — Forwarding. `rtl/pipeline/forward_unit.sv` — EX/MEM and MEM/WB bypass with correct priority.
- [ ] **Stage 21 [H]** — Load-use hazard. `rtl/pipeline/hazard_unit.sv` — detect, stall, bubble.
- [ ] **Stage 22 [H]** — Control hazards. Predict not-taken, resolve in EX, flush on mispredict.
- [ ] **Stage 23 [P]** — Pipeline assertions. Inline SVA for pipeline invariants (a flushed slot never retires, retirement is in program order, a stall holds IF/ID); formal runs on `forward_unit` and `hazard_unit`.
- [ ] **Stage 24 [P]** — Performance counters and CPI. Cycles, retired instructions, stall cycles by cause, flushes. `tools/perf/` reports CPI per program, plus performance checks on microbenchmarks (for example, a chain of N dependent loads must cost exactly N extra cycles).

## Phase 6 — Agent-driven verification loop

- [ ] **Stage 25 [A]** — Failure triage agent. Given a failing seed: reproduce, find the first divergence, shrink the program to a minimal reproducer, name the most likely stage and signal from the trace and waveform, and file `docs/bugs/BUG-NNN.md`. It does not edit RTL.
- [ ] **Stage 26 [A]** — Coverage closure agent. Reads the coverage holes, proposes generator constraints or directed tests aimed at them, reruns, and reports the before/after numbers. I approve each change.
- [ ] **Stage 27 [A]** — Mutation campaign. An agent injects realistic bugs into a scratch copy of the RTL (swapped operators, off-by-one indices, a dropped forwarding path, a missing flush), runs the regression ladder on each, and reports the kill rate and the survivors. Each survivor becomes a coverage or test task.
- [ ] **Stage 28** — Bug log and metrics. `docs/METRICS.md` — bugs found, by which method, how fast; mutant kill rate; coverage per milestone.

## Phase 7 — Extensions (pick one or two)

- [ ] **Stage 29 [P]** — RV32M. Single-cycle multiplier and an iterative divider that stalls the pipeline.
- [ ] **Stage 30 [H]** — Dynamic branch prediction. 2-bit BHT plus a small BTB, measured against predict-not-taken on the same programs.
- [ ] **Stage 31 [P]** — Instruction cache with a stall interface, and its effect on CPI.

## Phase 8 — Presentation

- [ ] **Stage 32** — Documentation. Datapath and pipeline diagrams, memory map, verification plan status, "how this was built" section (which parts are hand-written, which are agent-built, and how the agents are set up).
- [ ] **Stage 33** — Final polish. README rewrite with the metrics table, clean-clone verification. **Tag `v1.0.0`.**
