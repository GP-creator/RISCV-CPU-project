---
description: Run a mutation campaign - generate realistic RTL mutants, fan them out to parallel mutation-tester agents, and report the kill rate and survivors
argument-hint: [target: core_sc | core_pipe | <rtl file>] [count, default 40] [agents, default 4]
---

Run a mutation campaign against `$ARGUMENTS` (defaults: `core_pipe` if it exists, else
`core_sc`; 40 mutants; 4 parallel agents).

## 1. Make sure the baseline is green

Run `make lint`, `make unit-all`, `make compliance`, and `make regress N=50 SEED=1000` on the
unmodified tree. If anything fails, stop: mutation results on a red baseline mean nothing.

## 2. Generate mutants

Read the target RTL and its leaf modules and write `tests/build/mutation/mutants.json`.
Aim for mutants that imitate bugs real engineers make, spread across these categories:

| Category | Examples |
|----------|----------|
| operator | `+`↔`-`, `<`↔`<=`, `&`↔`|`, `>>>`↔`>>` |
| signedness | drop a `$signed`, swap SLT/SLTU paths |
| index / width | `[4:0]`→`[3:0]`, `[11:0]`→`[10:0]`, off-by-one in an immediate field |
| constant | wrong mux select constant, wrong funct3 in a case arm |
| control | drop a term from a stall or flush condition, invert a priority |
| forwarding | remove the `rd != 0` check, swap EX/MEM and MEM/WB priority, forward ALU result instead of `pc+4` for JAL |
| state | skip a pipeline register's `valid` clear on flush, write the register file on an illegal instruction |

Each mutant must lint (a mutant that fails to compile tests nothing). Skip mutants in
comments, the package's documentation, or the trace port itself.

## 3. Fan out

Split the list into N slices and launch N `mutation-tester` subagents **in parallel**,
each with its own slice and worktree name (`m0`, `m1`, ...). Wait for all of them.

## 4. Aggregate

Merge the `results-*.json` files and write `docs/METRICS.md` (create it or update the
mutation section):

- kill rate = killed / (total − invalid − equivalent)
- kills per rung (which layer of the verification earns its keep)
- table of survivors: id, category, location, description

## 5. Turn survivors into work

For each survivor, propose the cheapest check that would kill it: a coverage bin, a
generator mode, a directed test, an assertion, or a formal property. Don't implement them.
List them so the owner can choose. Then show him the summary and the survivor table.
