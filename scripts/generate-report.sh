#!/usr/bin/env bash
# Generate a markdown experiment report from kubectl state and logs.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

NAMESPACE="${CHAOS_NAMESPACE:-chaos-testing}"
OUTPUT_DIR="${REPORT_DIR:-${ROOT_DIR}/reports}"
HYPOTHESIS_FILE="${HYPOTHESIS_FILE:-}"

usage() {
  cat <<EOF
Usage: $(basename "$0") <experiment-name> [--output <file.md>]

Generates a post-experiment report with chaos CR status, pod events, and optional hypothesis.

Environment:
  CHAOS_NAMESPACE    Chaos namespace (default: chaos-testing)
  REPORT_DIR         Output directory (default: ./reports)
  HYPOTHESIS_FILE    Path to filled hypothesis template to embed
EOF
  exit 1
}

get_chaos_kind() {
  local manifest="${ROOT_DIR}/experiments/${1}.yml"
  grep -E '^kind:' "${manifest}" | awk '{print $2}' | head -1
}

get_resource_name() {
  local manifest="${ROOT_DIR}/experiments/${1}.yml"
  grep -E '^  name:' "${manifest}" | head -1 | awk '{print $2}'
}

main() {
  [[ $# -ge 1 ]] || usage
  local name="$1"
  shift || true

  local output=""
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --output) output="$2"; shift 2 ;;
      *) echo "Unknown option: $1" >&2; usage ;;
    esac
  done

  local kind resource manifest
  manifest="${ROOT_DIR}/experiments/${name}.yml"
  [[ -f "${manifest}" ]] || {
    echo "Error: experiment not found: ${manifest}" >&2
    exit 1
  }

  kind="$(get_chaos_kind "${name}")"
  resource="$(get_resource_name "${name}")"

  mkdir -p "${OUTPUT_DIR}"
  local ts
  ts="$(date -u +%Y%m%dT%H%M%SZ)"
  if [[ -z "${output}" ]]; then
    output="${OUTPUT_DIR}/${name}-${ts}.md"
  fi

  {
    echo "# Chaos Experiment Report: ${name}"
    echo ""
    echo "- **Generated:** $(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "- **Resource:** ${kind}/${resource}"
    echo "- **Namespace:** ${NAMESPACE}"
    echo ""

    if [[ -n "${HYPOTHESIS_FILE}" && -f "${HYPOTHESIS_FILE}" ]]; then
      echo "## Hypothesis"
      echo ""
      cat "${HYPOTHESIS_FILE}"
      echo ""
    fi

    echo "## Experiment manifest"
    echo ""
    echo '```yaml'
    cat "${manifest}"
    echo '```'
    echo ""

    echo "## Chaos Mesh status"
    echo ""
    echo '```yaml'
    kubectl get "${kind}" "${resource}" -n "${NAMESPACE}" -o yaml 2>/dev/null || echo "(resource not found)"
    echo '```'
    echo ""

    echo "## Target pod status"
    echo ""
    echo '```'
    kubectl get pods -n default -l app=target-service -o wide 2>/dev/null || echo "(no pods)"
    echo '```'
    echo ""

    echo "## Recent events (target namespace)"
    echo ""
    echo '```'
    kubectl get events -n default --sort-by='.lastTimestamp' 2>/dev/null | tail -20 || true
    echo '```'
    echo ""

    echo "## Verdict"
    echo ""
    echo "| Check | Result |"
    echo "|-------|--------|"
    if kubectl get "${kind}" "${resource}" -n "${NAMESPACE}" -o jsonpath='{.status.conditions[?(@.type=="AllRecovered")].status}' 2>/dev/null | grep -q True; then
      echo "| Recovery | PASS |"
    else
      echo "| Recovery | REVIEW |"
    fi
    echo ""
    echo "_Fill in steady-state impact, blast radius, and follow-up actions before archiving._"
  } > "${output}"

  echo "Report written: ${output}"
}

main "$@"
