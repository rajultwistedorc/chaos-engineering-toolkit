#!/usr/bin/env bash
# Delete a Chaos Mesh experiment and verify recovery.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
EXPERIMENTS_DIR="${ROOT_DIR}/experiments"

NAMESPACE="${CHAOS_NAMESPACE:-chaos-testing}"
WAIT_TIMEOUT="${ROLLBACK_WAIT:-120}"

usage() {
  cat <<EOF
Usage: $(basename "$0") <experiment-name> [--force]

Deletes the experiment CR. Chaos Mesh should recover injected faults automatically.

Options:
  --force   Skip confirmation prompt

Environment:
  CHAOS_NAMESPACE   Namespace (default: chaos-testing)
  ROLLBACK_WAIT     Seconds to wait for pod readiness (default: 120)
EOF
  exit 1
}

get_resource_name() {
  local manifest="$1"
  grep -E '^  name:' "${manifest}" | head -1 | awk '{print $2}'
}

get_chaos_kind() {
  local manifest="$1"
  grep -E '^kind:' "${manifest}" | awk '{print $2}' | head -1
}

confirm() {
  local name="$1"
  read -r -p "Delete chaos experiment '${name}' in ${NAMESPACE}? [y/N] " reply
  [[ "${reply}" =~ ^[Yy]$ ]]
}

main() {
  [[ $# -ge 1 ]] || usage
  local name="$1"
  local force=false
  shift || true

  if [[ "${1:-}" == "--force" ]]; then
    force=true
  fi

  local manifest="${EXPERIMENTS_DIR}/${name}.yml"
  if [[ ! -f "${manifest}" ]]; then
    echo "Error: experiment not found: ${manifest}" >&2
    exit 1
  fi

  local kind resource
  kind="$(get_chaos_kind "${manifest}")"
  resource="$(get_resource_name "${manifest}")"

  if [[ "${force}" != "true" ]]; then
    confirm "${resource}" || {
      echo "Aborted."
      exit 0
    }
  fi

  echo "Deleting ${kind}/${resource}..."
  kubectl delete -f "${manifest}" --ignore-not-found=true

  echo "Waiting up to ${WAIT_TIMEOUT}s for target pods to become Ready..."
  local deadline=$((SECONDS + WAIT_TIMEOUT))
  while [[ $SECONDS -lt $deadline ]]; do
    local not_ready
    not_ready="$(kubectl get pods -n default -l app=target-service --field-selector=status.phase!=Running 2>/dev/null | tail -n +2 | wc -l | tr -d ' ')"
    if [[ "${not_ready:-0}" == "0" ]]; then
      echo "All target pods appear running."
      exit 0
    fi
    sleep 5
  done

  echo "Warning: timeout waiting for full recovery. Inspect pods manually."
  kubectl get pods -n default -l app=target-service
  exit 1
}

main "$@"
