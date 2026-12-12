---
description: Run the regression ladder as far as it exists, then triage new failures in parallel
argument-hint: [N random seeds, default 100] [--no-triage]
---

Run the regression ladder from `docs/VERIFICATION_PLAN.md`, cheapest rung first, using
only the make targets that exist right now (`make help` lists them). Arguments: `$ARGUMENTS`.

1. `make lint`. Stop here on failure and show the lint output.
2. `make unit-all`.
3. `make formal`, `make compliance`, `make regress N=<N>` (default 100), and `make perf`,
   each only if the target exists.

## Summarize

```
rung         result      detail
lint         PASS
unit         PASS        6/6 modules
compliance   FAIL        rv32ui-p-sra, rv32ui-p-srai
random       FAIL        7/100 seeds
```

## Deduplicate failures

Group failing tests and seeds by failure signature: first-divergence field plus the
mnemonic of the diverging instruction plus the mnemonic of the instruction before it.
Failures with the same signature are probably one bug.

## Triage

Unless `--no-triage` was given: for each distinct signature, check `docs/bugs/` for an open
report that already matches it. For each new signature, launch a `triage` subagent on the
smallest failing representative. Launch them **in parallel**, at most 4 at a time. When
they finish, list the new bug reports with their one-line summaries.

Don't fix anything. End with the summary table, the bug list, and which rung should be
looked at first.
