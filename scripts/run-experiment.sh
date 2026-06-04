#!/usr/bin/env bash
# Run a Chaos Mesh experiment from the experiments/ directory.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
EXPERIMENTS_DIR="${ROOT_DIR}/experiments"

NAMESPACE="${CHAOS_NAMESPACE:-chaos-testing}"
DRY_RUN="${DRY_RUN:-false}"

usage() {
  cat <<EOF
Usage: $(basename "$0") <experiment-name> [options]

Arguments:
  experiment-name   Base name of YAML in experiments/ (e.g. cpu-stress, pod-kill)

Environment:
  CHAOS_NAMESPACE   Target namespace (default: chaos-testing)
  DRY_RUN           If true, only validate and print manifest (default: false)

Examples:
  $(basename "$0") cpu-stress
  DRY_RUN=true $(basename "$0") network-latency
EOF
  exit 1
}

ensure_namespace() {
  if ! kubectl get namespace "${NAMESPACE}" &>/dev/null; then
    echo "Creating namespace ${NAMESPACE}..."
    kubectl create namespace "${NAMESPACE}"
  fi
}

apply_experiment() {
  local manifest="$1"
  echo "Applying experiment: ${manifest}"
  if [[ "${DRY_RUN}" == "true" ]]; then
    kubectl apply --dry-run=client -f "${manifest}"
  else
    kubectl apply -f "${manifest}"
  fi
}

main() {
  [[ $# -ge 1 ]] || usage
  local name="$1"
  local manifest="${EXPERIMENTS_DIR}/${name}.yml"

  if [[ ! -f "${manifest}" ]]; then
    echo "Error: experiment not found: ${manifest}" >&2
    echo "Available experiments:" >&2
    ls -1 "${EXPERIMENTS_DIR}"/*.yml 2>/dev/null | xargs -n1 basename | sed 's/\.yml$//' >&2 || true
    exit 1
  fi

  command -v kubectl >/dev/null 2>&1 || {
    echo "Error: kubectl is required" >&2
    exit 1
  }

  ensure_namespace
  apply_experiment "${manifest}"

  echo ""
  echo "Experiment started. Monitor with:"
  echo "  ${SCRIPT_DIR}/monitor-experiment.sh ${name}"
  echo "Rollback with:"
  echo "  ${SCRIPT_DIR}/rollback-experiment.sh ${name}"
}

main "$@"
