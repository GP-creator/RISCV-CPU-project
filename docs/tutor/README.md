# Tutor lessons

Lesson plans for the hand-written parts of the core. In Claude Code, run `/tutor <name>`
and it walks through one lesson section by section: concept, task, example code for the
same pattern on made-up signals, then review against lint and the unit testbench. If
something's wrong it points you in the right direction once. Questions are collected as
you go and covered at the end. Say "override" to get the answer for the current section
only; overrides are logged in `overrides.md` (see the ownership rules in `CLAUDE.md`).

| # | `/tutor` name | File(s) | Roadmap stage |
|---|---------------|---------|---------------|
| 1 | `alu` | `rtl/common/alu.sv` | 3 |
| 2 | `regfile` | `rtl/common/regfile.sv` | 4 |
| 3 | `imm_gen` | `rtl/common/imm_gen.sv` | 5 |
| 4 | `branch_unit` | `rtl/common/branch_unit.sv` | 6 |
| 5 | `lsu` | `rtl/common/lsu.sv` | 7 |
| 6 | `decoder` | `rtl/common/decoder.sv` + `ctrl_t` in the package | 8 |
| 7 | `core_sc` | `rtl/single_cycle/core_sc.sv` + `trace_t` | 13 |
| 8 | `pipeline` | `rtl/pipeline/*` | 19–22 |
| 9 | `crt0` | `sw/crt0.S` | 10 |

Each lesson starts with a **port contract**. Contracts are fixed before any RTL is written
because the `spec-tb-writer` agent builds the testbench from the contract alone. If a
contract has to change, change the lesson file first, then regenerate the testbench.

Each lesson ends with **interview questions**. Answer them out loud before you tick the
stage.
