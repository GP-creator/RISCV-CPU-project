# Verification Plan

This is the plan the regression, the coverage model, and the agents all work from. When a
feature is added to the RTL it gets a row here first.

## 1. Scope

- **DUT:** RV32I core (single-cycle `core_sc`, five-stage `core_pipe`) and its leaf modules.
- **Out of scope:** privileged architecture, CSRs, interrupts, compressed instructions, multiple harts. RV32M joins scope if Stage 29 lands.
- **Golden reference:** Spike, run in `--isa=rv32i --log-commits` mode. A pass means the retirement trace from the RTL matches Spike's for every retired instruction, not only that the program printed the right answer.

## 2. Methodology: the regression ladder

Cheapest check first. A change has to clear each rung before the next one is worth running.

| Rung | What | Catches | Make target |
|------|------|---------|-------------|
| 0 | Lint, `-Wall`, warnings are errors | Width mismatches, latches, unused or undriven signals | `make lint` |
| 1 | Unit testbenches, directed and random against a reference model | Leaf-module logic bugs | `make unit-all` |
| 2 | Formal (SymbiYosys), bounded proofs on leaf and hazard modules | Corner cases random stimulus is unlikely to reach | `make formal` |
| 3 | ISA compliance: `rv32ui-p-*` in cosim | Wrong instruction semantics | `make compliance` |
| 4 | Directed programs (sort, sieve, GCD, UART) in cosim | Integration bugs, MMIO | `make cosim PROG=…` |
| 5 | Constrained-random programs in cosim, many seeds | Hazard interactions, rare orderings | `make regress N=…` |
| 6 | Performance checks on microbenchmarks | Correct but slow: missed forwarding, extra stalls, needless flushes | `make perf` |
| 7 | Mutation campaign | Holes in all of the above | agent-driven, see `.claude/agents/mutation-tester.md` |

## 3. Feature list

| ID | Feature | Check method | Coverage items |
|----|---------|--------------|----------------|
| F1 | ALU, all 10 ops | Unit (rung 1), formal equivalence (rung 2) | Each op × operand class {0, 1, −1, MIN, MAX, other}; shift amount {0, 1, 31, B with bits above [4:0] set} |
| F2 | Register file, `x0` hardwired | Unit, formal | Write to x0; read-after-write same cycle (bypass on/off); both ports reading the same register |
| F3 | Immediate formats I/S/B/U/J | Unit | Sign bit 0 and 1 for every format; all-ones immediate |
| F4 | Branch conditions | Unit, cosim | Each of 6 conditions × {taken, not taken} × {equal operands, signed/unsigned disagree} |
| F5 | Loads and stores, all widths | Unit, cosim | Width × byte offset {0,1,2,3}; sign bit 0/1 on LB/LH; store then load same address |
| F6 | Decoder, illegal instruction detection | Unit, formal | Every legal opcode; reserved funct7; reserved funct3 on loads/stores/branches; compressed-looking encodings |
| F7 | Jumps and link | Cosim | JAL forward/back; JALR with odd target (bit 0 cleared); `rd = x0` |
| F8 | Data forwarding (pipeline) | Cosim random, formal on `forward_unit` | RAW distance 1, 2, 3 on rs1 and rs2; both operands forwarded at once; producer `rd = x0` must not forward |
| F9 | Load-use stall | Cosim random, perf check | Load followed by dependent instruction at distance 1 and 2; load into x0 |
| F10 | Control hazards | Cosim random, perf check | Taken branch, not-taken branch, JAL, JALR; branch directly after a stall; back-to-back branches |
| F11 | MMIO (UART, halt, counter) | Directed programs | Each register written; halt from inside a loop |
| F12 | Performance counters | Perf checks | Counter values on microbenchmarks with known exact answers |

## 4. Coverage model

Collected by `tools/cov/` from retirement traces (plus pipeline event signals once Stage 24
exposes them). Bins:

- **Instruction:** every RV32I mnemonic retired at least 50 times across the regression.
- **Operand values:** `rs1` and `rs2` value class per instruction, as in F1.
- **Register fields:** `rd = x0`, `rs1 = rs2`, `rd = rs1`.
- **Hazards (pipeline):** RAW distance × source operand; load-use distance; stall during flush.
- **Control flow:** branch condition × outcome × direction (forward/backward).
- **Memory:** access width × byte offset × load/store; store-to-load to the same word at distance 1–3.
- **Crosses:** hazard distance × producing instruction class {ALU, load, JAL/JALR, LUI/AUIPC}.

## 5. Sign-off criteria

| Milestone | Criteria |
|-----------|----------|
| M1 | Lint and unit clean; all `rv32ui-p-*` pass in cosim on `core_sc` |
| M2 | 1,000 random seeds clean; instruction and operand coverage 100%; CI green |
| M3 | Everything in M2 on `core_pipe`; hazard coverage 100%; perf checks pass |
| M4 | Mutation kill rate reported, every surviving mutant either killed by a new test or explained in `docs/METRICS.md` |

## 6. Bug tracking

Every real bug gets `docs/bugs/BUG-NNN.md`: symptom, minimal reproducer, root cause, fix
commit, which rung caught it, and which rung *should* have caught it earlier if that
differs.
