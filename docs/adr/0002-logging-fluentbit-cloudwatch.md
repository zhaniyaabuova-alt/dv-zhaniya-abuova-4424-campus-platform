# 0002. Central logs: Fluent Bit → CloudWatch Logs (variant cloud-logging-fluentbit)

Status: accepted · Date: 2026-12-11

## Context
The app writes one JSON line per request with a `request_id`. I need all pod logs in one place, a query that
follows one `request_id`, and a retention period.

## Decision
Fluent Bit runs as a DaemonSet (Helm chart `fluent/fluent-bit`), tails `/var/log/containers/*.log`, adds
Kubernetes metadata, merges the JSON fields of the app (`Merge_Log On`) and sends everything to the log group
`/dv-zhaniya-abuova-4424/k8s`, one stream per pod. Credentials come from the node's instance profile through
IMDSv2 (hop limit 2). The log group is created by Terraform with **7-day retention**.

Query (CloudWatch Logs Insights):
```
fields @timestamp, kubernetes.pod_name, method, path, status, duration_ms
| filter request_id = "demo-zhaniya-0001"
| sort @timestamp asc
```

## Why 7 days
Logs are for debugging recent incidents; the free tier gives 5 GB, and 7 days keeps the volume small.
Long-term data (the DB) is protected by backups, not by logs.

## Alternatives
* Loki + Alloy in the cluster: no AWS bill, but more RAM on my only node, and not my variant.
* CloudWatch agent: works, but Fluent Bit is lighter and Kubernetes-aware.

## Consequences
+ Logs survive the node (they are outside the cluster). + No keys in the cluster.
− Costs a little per GB; noisy pods must stay at LOG_LEVEL=INFO.
