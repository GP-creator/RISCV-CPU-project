#RISCV-CPU-project master build file
#targets are added stage by stage as the pieces they drive come into existence;
#docs/ROADMAP.md tracks what has landed

SHELL := /bin/bash
.DEFAULT_GOAL := help

VERILATOR ?= verilator
PYTHON    ?= python3

#warnings are errors on this project: a lint warning on RTL this small almost always
#means the hardware is wrong, not that the linter is fussy
LINT_FLAGS := --lint-only -Wall --quiet

#synthesizable sources only, in dependency order - the package has to come first because
#everything else imports it
PKG_SRC  := $(wildcard rtl/common/rv32i_pkg.sv)
RTL_SRCS := $(PKG_SRC) \
            $(filter-out rtl/common/rv32i_pkg.sv,$(wildcard rtl/common/*.sv)) \
            $(wildcard rtl/single_cycle/*.sv) \
            $(wildcard rtl/pipeline/*.sv) \
            $(wildcard rtl/soc/*.sv)

#library search paths, so a module instantiating a submodule resolves it by filename
#instead of every command line having to list the whole dependency tree
INC_DIRS := -Irtl/common -Irtl/single_cycle -Irtl/pipeline -Irtl/soc

#assembler output and compiled sims land here and are never committed
BUILD_DIR := tests/build

#unit testbenches: tb/unit/tb_<mod>.sv checks the module <mod> found on INC_DIRS.
#testbenches are not held to -Wall (they use wide reference math on purpose), but
#they still have to build without errors
SEED     ?= 1
TB_FLAGS := --binary --timing -j 0 -Wno-fatal -Wno-lint -Wno-style
UNIT_TBS := $(notdir $(basename $(wildcard tb/unit/tb_*.sv)))

.PHONY: help lint unit unit-all clean

help:
	@echo "RISCV-CPU-project - available targets"
	@echo ""
	@echo "  make help                  show this list"
	@echo "  make lint                  verilator --lint-only -Wall over all RTL"
	@echo "  make unit MOD=alu [SEED=n] build and run tb/unit/tb_alu.sv"
	@echo "  make unit-all [SEED=n]     run every unit testbench"
	@echo "  make clean                 remove build artifacts, waveforms, and caches"
	@echo ""
	@echo "further targets appear as stages land - see docs/ROADMAP.md"

#each source is linted as its own top module rather than all of them in one pass.
#verilator needs exactly one top, and leaf modules that nothing instantiates yet would
#otherwise look like competing tops; this way every file is checked on its own terms
#and an unused port or a width mismatch cannot hide behind a parent.
lint:
	@if [ -z "$(strip $(RTL_SRCS))" ]; then \
	  echo "lint: no RTL sources yet - nothing to check"; \
	else \
	  for src in $(RTL_SRCS); do \
	    top=$$(basename $$src .sv); \
	    if [ "$$src" = "$(PKG_SRC)" ]; then files="$$src"; else files="$(PKG_SRC) $$src"; fi; \
	    echo "lint: $$src"; \
	    $(VERILATOR) $(LINT_FLAGS) $(INC_DIRS) $$files --top-module $$top || exit 1; \
	  done; \
	  echo "lint: clean"; \
	fi

unit:
	@if [ -z "$(MOD)" ]; then echo "usage: make unit MOD=<module>  (e.g. MOD=alu)"; exit 1; fi
	@if [ ! -f tb/unit/tb_$(MOD).sv ]; then echo "unit: no testbench tb/unit/tb_$(MOD).sv"; exit 1; fi
	@mkdir -p $(BUILD_DIR)/unit
	@echo "unit: building tb_$(MOD)"
	@$(VERILATOR) $(TB_FLAGS) $(INC_DIRS) $(PKG_SRC) tb/unit/tb_$(MOD).sv \
	  --top-module tb_$(MOD) -Mdir $(BUILD_DIR)/unit/$(MOD) -o tb_$(MOD)
	@echo "unit: running tb_$(MOD) with seed $(SEED)"
	@$(BUILD_DIR)/unit/$(MOD)/tb_$(MOD) +verilator+seed+$(SEED)

#keeps going after a failure so one broken module does not hide the state of the rest
unit-all:
	@fail=0; for tb in $(UNIT_TBS); do \
	  $(MAKE) --no-print-directory unit MOD=$${tb#tb_} SEED=$(SEED) || fail=1; \
	done; \
	if [ $$fail -ne 0 ]; then echo "unit-all: FAILURES"; exit 1; else echo "unit-all: all passed"; fi

clean:
	@rm -rf obj_dir $(BUILD_DIR) .pytest_cache
	@find . -type d -name '__pycache__' -prune -exec rm -rf {} +
	@find . -type f -name '*.vcd' -delete
	@echo "clean: done"
