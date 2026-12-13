# Port contracts

One file per RTL module: the module header and the behaviour the rest of the design is
allowed to rely on. A contract is fixed before the module's RTL is written, because the
unit testbench is generated from it by the `spec-tb-writer` agent, which never reads the
RTL under test.

To change a contract, edit the file here first, then regenerate the testbench.

| Module | Contract | Roadmap stage |
|--------|----------|---------------|
| `alu` | [alu.md](alu.md) | 3 |
| `regfile` | [regfile.md](regfile.md) | 4 |
| `imm_gen` | [imm_gen.md](imm_gen.md) | 5 |
| `branch_unit` | [branch_unit.md](branch_unit.md) | 6 |
| `lsu` | [lsu.md](lsu.md) | 7 |
| `decoder` | [decoder.md](decoder.md) | 8 |
| `core_sc` | [core_sc.md](core_sc.md) | 13 |
