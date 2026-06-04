.PHONY: help validate run monitor rollback report list clean

EXP ?= cpu-stress
CHAOS_NAMESPACE ?= chaos-testing
ROOT := $(dir $(abspath $(lastword $(MAKEFILE_LIST))))

export CHAOS_NAMESPACE

help:
	@echo "Chaos Engineering Toolkit"
	@echo ""
	@echo "Targets:"
	@echo "  make list              List available experiments"
	@echo "  make validate          Validate experiment YAML files"
	@echo "  make run EXP=<name>    Apply experiment (e.g. EXP=cpu-stress)"
	@echo "  make monitor EXP=<name>  Monitor active experiment"
	@echo "  make rollback EXP=<name> Delete experiment and wait for recovery"
	@echo "  make report EXP=<name> Generate markdown report"
	@echo "  make clean             Remove generated reports"
	@echo ""
	@echo "Variables: EXP, CHAOS_NAMESPACE, HYPOTHESIS_FILE, DRY_RUN"

list:
	@ls -1 $(ROOT)experiments/*.yml | xargs -n1 basename | sed 's/\.yml$$//'

validate:
	@echo "Validating experiments..."
	@for f in $(ROOT)experiments/*.yml; do \
		echo "  $$f"; \
		grep -q '^apiVersion: chaos-mesh.org' "$$f" || (echo "Missing Chaos Mesh apiVersion in $$f" && exit 1); \
		grep -q '^kind:' "$$f" || (echo "Missing kind in $$f" && exit 1); \
	done
	@echo "Checking shell scripts..."
	@command -v shellcheck >/dev/null 2>&1 && shellcheck $(ROOT)scripts/*.sh || echo "shellcheck not installed; skipping"
	@echo "OK"

run:
	@$(ROOT)scripts/run-experiment.sh $(EXP)

monitor:
	@$(ROOT)scripts/monitor-experiment.sh $(EXP)

rollback:
	@$(ROOT)scripts/rollback-experiment.sh $(EXP) --force

report:
	@$(ROOT)scripts/generate-report.sh $(EXP)

clean:
	rm -rf $(ROOT)reports
