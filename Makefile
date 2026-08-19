#RISCV-CPU-project master build file
#targets are added stage by stage as the pieces they drive come into existence;
#docs/ROADMAP.md tracks what has landed

SHELL := /bin/bash
.DEFAULT_GOAL := help

VERILATOR ?= verilator
PYTHON    ?= python3

#warnings are errors on this project: a lint warning on RTL this small almost always
#means the hardware is wrong, not that the linter is fussy
LINT_FLAGS := --lint-only -Wall

#synthesizable sources only, in dependency order - the package has to come first because
#everything else imports it
RTL_SRCS := $(wildcard rtl/common/rv32i_pkg.sv) \
            $(filter-out rtl/common/rv32i_pkg.sv,$(wildcard rtl/common/*.sv)) \
            $(wildcard rtl/single_cycle/*.sv) \
            $(wildcard rtl/pipeline/*.sv) \
            $(wildcard rtl/soc/*.sv)

#assembler output and compiled sims land here and are never committed
BUILD_DIR := tests/build

.PHONY: help lint clean

help:
	@echo "RISCV-CPU-project - available targets"
	@echo ""
	@echo "  make help    show this list"
	@echo "  make lint    verilator --lint-only -Wall over all RTL"
	@echo "  make clean   remove build artifacts, waveforms, and caches"
	@echo ""
	@echo "further targets appear as stages land - see docs/ROADMAP.md"

lint:
	@if [ -z "$(strip $(RTL_SRCS))" ]; then \
	  echo "lint: no RTL sources yet - nothing to check"; \
	else \
	  $(VERILATOR) $(LINT_FLAGS) -Irtl/common $(RTL_SRCS) && echo "lint: clean"; \
	fi

clean:
	@rm -rf obj_dir $(BUILD_DIR) .pytest_cache
	@find . -type d -name '__pycache__' -prune -exec rm -rf {} +
	@find . -type f -name '*.vcd' -delete
	@echo "clean: done"
