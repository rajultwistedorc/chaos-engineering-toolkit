# Chaos Engineering Toolkit

Reusable [Chaos Mesh](https://chaos-mesh.org/) experiments, shell automation, Grafana dashboards, and runbooks for controlled fault injection on Kubernetes.

## Repository layout

```
chaos-engineering-toolkit/
├── experiments/          # Chaos Mesh CR manifests
├── scripts/              # Run, monitor, rollback, report
├── monitoring/           # Grafana dashboard JSON
├── docs/                 # Runbook and hypothesis template
├── .github/workflows/    # CI validation
├── Makefile              # Common tasks
└── README.md
```

## Quick start

1. Install Chaos Mesh on your cluster and create the chaos namespace:

   ```bash
   kubectl create namespace chaos-testing
   ```

2. Label a test deployment (adjust selectors in `experiments/*.yml` as needed):

   ```bash
   kubectl label pods -l app=target-service app=target-service --overwrite
   ```

3. Run an experiment:

   ```bash
   make run EXP=cpu-stress
   make monitor EXP=cpu-stress
   make rollback EXP=cpu-stress
   make report EXP=cpu-stress
   ```

4. Import `monitoring/chaos-dashboard.json` into Grafana during the run.

## Experiments

| Name | File | Chaos type |
|------|------|------------|
| CPU stress | `experiments/cpu-stress.yml` | StressChaos |
| Memory hog | `experiments/memory-hog.yml` | StressChaos |
| Network latency | `experiments/network-latency.yml` | NetworkChaos |
| Pod kill | `experiments/pod-kill.yml` | PodChaos |
| Node failure (simulated) | `experiments/node-failure.yml` | PodChaos |
| DNS chaos | `experiments/dns-chaos.yml` | DNSChaos |

See [docs/experiment-runbook.md](docs/experiment-runbook.md) for the full operational procedure.

## Scripts

| Script | Purpose |
|--------|---------|
| `scripts/run-experiment.sh` | Apply experiment manifest |
| `scripts/monitor-experiment.sh` | Poll chaos CR and pod health |
| `scripts/rollback-experiment.sh` | Delete experiment and wait for recovery |
| `scripts/generate-report.sh` | Markdown report with status and events |

Environment variables: `CHAOS_NAMESPACE`, `DRY_RUN`, `HYPOTHESIS_FILE`, `REPORT_DIR`.

## Makefile targets

```bash
make help
make validate          # YAML lint (local)
make run EXP=pod-kill
make monitor EXP=pod-kill
make rollback EXP=pod-kill
make report EXP=pod-kill
```

## CI

GitHub Actions validates experiment YAML structure and script shell syntax on push and pull request.

## Safety

Use only in approved environments. Tune selectors, duration, and blast radius before production-adjacent game days. Never skip rollback verification.

## License

MIT — use and adapt freely; no warranty for production impact.
