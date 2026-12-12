# RISCV-CPU-project

An RV32I processor in SystemVerilog, simulated with Verilator and verified against
Spike with a layered verification environment.

The project builds two cores that share the same verified leaf modules — a single-cycle
implementation first, then a classic five-stage pipeline with forwarding and hazard
detection — and the infrastructure to verify them the way a CPU team would: unit
testbenches against reference models, bounded formal proofs, the official `riscv-tests`
suite, instruction-by-instruction co-simulation against Spike, a constrained-random
instruction generator, functional coverage, performance checks, and a mutation campaign
that measures how many injected bugs the environment actually catches.

It is built in reviewable stages, one push at a time, so the commit history shows the
machine being assembled from parts that were each tested in isolation.

Work in progress. See [docs/ROADMAP.md](docs/ROADMAP.md) for the stage list and current
status, and [docs/VERIFICATION_PLAN.md](docs/VERIFICATION_PLAN.md) for what is checked and how.

## How this is built

Two working modes, and each stage in the roadmap says which one it used.

- **Hand-written RTL.** The datapath, the leaf modules, and the pipeline hazard logic are
  written by hand. Claude Code is set up as a tutor for these (`/tutor <module>`): it walks
  through the design section by section and reviews the result, but does not write it.
- **Agent-built verification infrastructure.** The co-simulation harness, random program
  generator, coverage collection, and CI are built with Claude Code agents, and a set of
  project-specific subagents in [`.claude/agents/`](.claude/agents/) run the verification
  loop: writing unit testbenches from the spec without reading the RTL, triaging failing
  seeds down to minimal reproducers, closing coverage holes, and running mutation campaigns.

## Quick start

```bash
make help                 # list targets
make lint                 # verilator -Wall over all RTL
make unit MOD=alu         # one unit testbench
make unit-all SEED=42     # every unit testbench, chosen seed
```

## License

MIT — see [LICENSE](LICENSE).
