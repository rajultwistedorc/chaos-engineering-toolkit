# Chaos Experiment Runbook

Operational guide for running experiments from this toolkit with [Chaos Mesh](https://chaos-mesh.org/).

## Prerequisites

- Kubernetes cluster with Chaos Mesh installed (`chaos-mesh` namespace)
- `kubectl` configured with permissions to create/delete chaos CRs
- Target workloads labeled `app: target-service` in namespace `default` (adjust manifests as needed)
- Grafana + Prometheus (optional) with dashboard from `monitoring/chaos-dashboard.json`

## Pre-flight checklist

| Step | Action |
|------|--------|
| 1 | Confirm environment is **non-production** or approved game day window |
| 2 | Copy `docs/hypothesis-template.md` and fill steady-state metrics |
| 3 | Verify blast radius: selectors in `experiments/*.yml` |
| 4 | Ensure on-call and stakeholders are notified |
| 5 | Import or open Grafana chaos dashboard |

## Running an experiment

```bash
# From repository root
make run EXP=cpu-stress

# Or directly
./scripts/run-experiment.sh cpu-stress
```

In another terminal:

```bash
./scripts/monitor-experiment.sh cpu-stress
```

## Experiment catalog

| Experiment | Kind | Intent |
|------------|------|--------|
| `cpu-stress` | StressChaos | Validate autoscaling / latency under CPU pressure |
| `memory-hog` | StressChaos | OOM behavior and memory limits |
| `network-latency` | NetworkChaos | Timeout/retry handling under delay |
| `pod-kill` | PodChaos | Single pod failure and recovery time |
| `node-failure` | PodChaos (pod-failure) | Simulated node evacuation blast radius |
| `dns-chaos` | DNSChaos | Dependency failure when DNS errors |

## Abort and rollback

```bash
./scripts/rollback-experiment.sh cpu-stress
# Non-interactive
./scripts/rollback-experiment.sh cpu-stress --force
```

If rollback fails:

1. `kubectl delete -n chaos-testing --all stresschaos,networkchaos,podchaos,dnschaos`
2. Restart affected deployments: `kubectl rollout restart deployment/target-service`
3. Escalate per incident process

## Post-experiment

```bash
HYPOTHESIS_FILE=./my-hypothesis.md ./scripts/generate-report.sh cpu-stress
```

Archive the report, update runbooks, and file follow-up tickets for failed hypotheses.

## Safety rules

- Never run `node-failure` against production without explicit change approval
- Cap `duration` in manifests; prefer short iterations with repeat runs
- One active experiment per target selector unless designing combination tests
- Always run rollback and confirm steady state before the next experiment
