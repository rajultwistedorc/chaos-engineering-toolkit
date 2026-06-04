#!/usr/bin/env bash
# Monitor an active Chaos Mesh experiment and related pod health.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

NAMESPACE="${CHAOS_NAMESPACE:-chaos-testing}"
INTERVAL="${MONITOR_INTERVAL:-10}"
MAX_ITERATIONS="${MONITOR_MAX_ITER:-36}"

usage() {
  cat <<EOF
Usage: $(basename "$0") <experiment-name>

Polls Chaos Mesh CR status and target pod readiness until experiment completes
or MAX_ITERATIONS is reached.

Environment:
  CHAOS_NAMESPACE      Namespace for chaos resources (default: chaos-testing)
  MONITOR_INTERVAL     Seconds between polls (default: 10)
  MONITOR_MAX_ITER     Max poll iterations (default: 36)
EOF
  exit 1
}

get_chaos_kind() {
  local name="$1"
  local manifest="${ROOT_DIR}/experiments/${name}.yml"
  grep -E '^kind:' "${manifest}" | awk '{print $2}' | head -1
}

status_chaos() {
  local kind="$1"
  local name="$2"
  kubectl get "${kind}" "${name}" -n "${NAMESPACE}" -o jsonpath='{.status.experiment.containerRecords}{.status.conditions}' 2>/dev/null || echo "unknown"
}

main() {
  [[ $# -ge 1 ]] || usage
  local name="$1"
  local kind
  kind="$(get_chaos_kind "${name}")"

  echo "Monitoring ${kind}/${name} in namespace ${NAMESPACE}"
  echo "Press Ctrl+C to stop monitoring (experiment continues running)"
  echo "---"

  local i=0
  while [[ $i -lt $MAX_ITERATIONS ]]; do
    local ts
    ts="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "[${ts}] ${kind}/${name}"

    kubectl get "${kind}" "${name}" -n "${NAMESPACE}" -o wide 2>/dev/null || {
      echo "  Resource not found (may have finished or been deleted)"
    }

    echo "  Target pods (label app=target-service):"
    kubectl get pods -n default -l app=target-service -o wide 2>/dev/null || echo "  (none or namespace differs)"

    if kubectl get "${kind}" "${name}" -n "${NAMESPACE}" -o jsonpath='{.status.conditions[?(@.type=="AllInjected")].status}' 2>/dev/null | grep -q True; then
      echo "  Injection: active"
    fi

    if kubectl get "${kind}" "${name}" -n "${NAMESPACE}" -o jsonpath='{.status.conditions[?(@.type=="AllRecovered")].status}' 2>/dev/null | grep -q True; then
      echo "  Recovery: complete"
      echo "Experiment appears recovered. Exiting monitor."
      exit 0
    fi

    sleep "${INTERVAL}"
    i=$((i + 1))
  done

  echo "Max iterations reached. Check Chaos Mesh dashboard or run rollback."
}

main "$@"
