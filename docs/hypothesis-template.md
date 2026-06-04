# Chaos Experiment Hypothesis

> Copy this file per experiment run (e.g. `hypotheses/2026-06-03-cpu-stress.md`) and attach to the generated report via `HYPOTHESIS_FILE`.

## Metadata

| Field | Value |
|-------|-------|
| **Experiment** | _e.g. cpu-stress_ |
| **Owner** | _name / team_ |
| **Date** | _YYYY-MM-DD_ |
| **Environment** | _staging / game-day_ |
| **Chaos namespace** | chaos-testing |

## Steady state (before chaos)

Define what “normal” looks like and how you measure it.

| Signal | Baseline | Source |
|--------|----------|--------|
| Availability / success rate | _e.g. 99.9% over 5m_ | Prometheus / SLI |
| p99 latency | _e.g. < 200ms_ | Grafana |
| Error budget | _e.g. none consumed_ | SLO dashboard |
| Ready replicas | _e.g. 3/3_ | `kubectl get pods` |

## Hypothesis

> If we inject **\<fault\>** into **\<target\>**, then **\<observable effect\>** will remain within **\<threshold\>** because **\<resilience mechanism\>**.

**Example:**

> If we inject CPU stress at 80% load on one `target-service` pod for 5 minutes, then p99 latency will stay below 500ms and error rate below 1% because HPA adds replicas and the load balancer sheds unhealthy endpoints.

## Blast radius

- **Namespaces affected:** _
- **Services / labels:** _
- **Duration:** _
- **Rollback plan:** `scripts/rollback-experiment.sh <name>`

## Abort criteria

Stop the experiment early (rollback) if any condition is true:

- [ ] Error rate exceeds _X%_ for _Y_ minutes
- [ ] Customer-facing incident opened
- [ ] Data loss or corruption suspected
- [ ] Recovery not observed within _Z_ minutes

## Observations (during / after)

| Time (UTC) | Event | Metric / note |
|------------|-------|----------------|
| | Experiment started | |
| | Peak impact | |
| | Rollback executed | |
| | Steady state restored | |

## Result

| Outcome | ☐ Confirmed  ☐ Rejected  ☐ Inconclusive |
|---------|----------------------------------------|

**Summary:** _

**Follow-ups:**

- [ ] _
- [ ] _
