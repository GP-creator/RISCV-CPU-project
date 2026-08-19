# RISCV-CPU-project

A simulated RISC-V **RV32I** processor written in SystemVerilog and verified with Verilator.

The project builds two cores that share the same verified leaf modules — a single-cycle
implementation first, then a classic five-stage pipeline with forwarding and hazard
detection — along with a self-contained Python assembler, a self-checking test program for
every one of the 37 base integer instructions, and a small SoC with unified memory and
memory-mapped I/O. It is built up in reviewable stages, one push at a time, so the commit
history shows the machine being assembled from parts that were each tested in isolation.

Work in progress. See [docs/ROADMAP.md](docs/ROADMAP.md) for the stage list and current
status.

## License

MIT — see [LICENSE](LICENSE).
