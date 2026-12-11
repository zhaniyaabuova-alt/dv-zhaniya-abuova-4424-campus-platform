# Changelog

All notable changes. Format: [Keep a Changelog](https://keepachangelog.com/), versions: [SemVer](https://semver.org/).

## [1.0.0] - 2026-12-11
### Added
- Home page explains the Language exchange idea.
- README with architecture diagram, deploy and rollback docs, troubleshooting; 5 ADRs; cost estimate; runbook.

## [0.2.0] - 2026-12-11
### Added
- Prometheus + Alertmanager + Grafana (kube-prometheus-stack), ServiceMonitors for the app and mysqld-exporter.
- Grafana RED dashboard as JSON in `k8s/monitoring/dashboards/campus-red.json`.
- Alert rules: 5xx > 4 %, p95 > 400 ms, MySQL down, pod restarts.
- Fluent Bit → CloudWatch Logs `/dv-zhaniya-abuova-4424/k8s`, 7-day retention.

## [0.1.0] - 2026-12-11
### Added
- Theme “Language exchange”, password policy min 15 + symbol.
- Terraform: VPC 10.194.0.0/16, public/private subnets, security group, EC2 + k3s bootstrap, Elastic IP,
  ECR (immutable tags), S3 backups (30-day lifecycle) and uploads, SSM placeholders, CloudWatch log group.
- Kubernetes: app Deployment (2 replicas, probes, limits), Service, Traefik Ingress, HPA 70 %, PDB;
  MySQL 8.4 StatefulSet + PVC, roles admin / app_rw / app_ro, validate_password, NetworkPolicy.
- CI gates: gitleaks, Trivy image, pip-audit, Checkov IaC, password policy.
- Ops scripts: backup, restore, healthcheck, sync-secrets, rotation; systemd backup timer 02:36 UTC.
- CD on main (SHA tags in ECR), release on `v*` behind the `prod` environment, rollback workflow.
