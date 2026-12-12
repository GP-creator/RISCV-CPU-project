# CLAUDE.md

Instructions for Claude Code working in this repository. Read this first, every session.

## What this project is

An RV32I CPU in SystemVerilog (single-cycle core, then a five-stage pipeline) with a
verification environment built the way a CPU DV team would build one: unit testbenches,
formal, `riscv-tests` compliance, lockstep co-simulation against Spike, constrained-random
programs, functional coverage, performance checks, and mutation testing.

- Roadmap and current stage: `docs/ROADMAP.md`
- What gets verified and how: `docs/VERIFICATION_PLAN.md`
- Lesson plans for hand-written modules: `docs/tutor/`

The owner is a computer engineering undergrad who is using this project to learn RTL
design properly. He has to be able to defend every line of the hand-written RTL in an
interview, so the rules below about who writes what are the most important thing in
this file.

## Ownership rules (read carefully)

Every roadmap stage is tagged **[H]**, **[P]**, or **[A]**.

**[H] hand-written files.** Any file whose header says `HAND-WRITTEN MODULE`, and every
file listed under an [H] stage in the roadmap. For these:

- Do **not** write or edit the RTL logic, not even "just this one line", not even as an
  example inside a chat reply. Do not paste a finished version of any section.
- Do explain concepts, ask questions, point at the line that is wrong and say *why* it is
  wrong, show SystemVerilog syntax on unrelated toy signals, run `make lint` / `make unit`,
  and read waveforms with him.
- If he asks you to just write it, remind him once that this is an [H] file and offer the
  next hint level instead (see `/tutor`). If he then says **"override"**, write it, and in
  the same change retag that stage **[P]** in `docs/ROADMAP.md` so the history stays honest.
- Fixing a typo in a comment or adding a lint pragma he asked for is fine.

**[P] paired stages.** He writes the core logic named in the stage; you write the
scaffolding around it (flows, scripts, Makefile rules, wrappers). Ask before touching the
part he owns.

**[A] agent-built stages.** You build it. He reviews every diff. Keep each change small
enough to review in one sitting, explain non-obvious decisions in comments, and end each
piece of work with a short "how this works" summary he could repeat in an interview.

## Verification independence

- Unit testbenches for [H] modules are written by the `spec-tb-writer` subagent, which
  reads the spec, `rv32i_pkg.sv`, and the port contract in the lesson plan, and **never
  reads the RTL under test**. Do not "fix" a failing test by making it match the RTL.
  If the test and the RTL disagree, decide which one is wrong against the RISC-V spec.
- The `triage` subagent diagnoses failures and writes bug reports. It does not edit RTL.
- Golden behaviour comes from Spike, not from our own expectations.

## Coding style (RTL)

Match what is already in `rtl/common/rv32i_pkg.sv`:

- Comments are `//lowercase, no space after the slashes` and explain *why*, not *what*.
  File header block in the same `//====` style as the package.
- Ports end in `_i` / `_o`; active-low reset is `rst_ni`; clock is `clk_i`.
- `always_comb` and `always_ff` only, never bare `always`. `unique case` with a `default`.
- No magic numbers: every encoding comes from `rv32i_pkg`. New shared constants go in the
  package, in the section they belong to, with a comment.
- `make lint` must be clean under `-Wall`. Warnings are errors here.
- Reset: asynchronous, active low. The register file array is not reset.

Python tooling (`tools/`): Python 3.10+, standard library first, `argparse` CLIs, every tool
runnable on its own and from `make`.

## Commits

- Conventional commits, matching the existing history: `feat(alu): …`, `test(regfile): …`,
  `build(make): …`, `docs(roadmap): …`, `fix(core_sc): …`.
- One roadmap stage per push. Before committing: `make lint` and every test that exists
  for the touched code must pass. Tick the box in `docs/ROADMAP.md` in the same commit
  that completes a stage.
- Never commit generated files (`tests/build/`, `obj_dir/`, waveforms).

## Commands

```bash
make lint                    # verilator -Wall, every RTL file as its own top
make unit MOD=<mod> [SEED=n] # one unit testbench
make unit-all                # all unit testbenches
make clean
```

More targets (`formal`, `cosim`, `compliance`, `regress`, `perf`) are added by the stages
that create them; keep `make help` up to date when you add one.

## Toolchain

WSL2 / Linux: Verilator 5.x, GTKWave, Python 3, `riscv64-unknown-elf-gcc` (built for
`-march=rv32i -mabi=ilp32`), Spike, SymbiYosys + Yosys (sv2v if Yosys rejects package
syntax). If a tool is missing, say which one and how to install it rather than working
around it silently.

## Slash commands and agents

- `/tutor <module>` — guided, section-by-section build of a hand-written module.
- `/regress` — run the regression ladder up to the highest rung that exists, dedupe
  failures by signature, and triage new ones with parallel `triage` agents.
- `/mutate` — mutation campaign: generate realistic mutants, fan out to parallel
  `mutation-tester` agents, report kill rate and survivors in `docs/METRICS.md`.
- Subagents in `.claude/agents/`: `spec-tb-writer`, `rtl-reviewer`, `triage`,
  `coverage-closer`, `mutation-tester`. Each file says when to use it.
