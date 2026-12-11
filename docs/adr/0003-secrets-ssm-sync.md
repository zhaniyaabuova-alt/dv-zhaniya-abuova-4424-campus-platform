# 0003. Secrets: SSM Parameter Store SecureString + sync script to Kubernetes Secrets

Status: accepted · Date: 2026-12-11

## Context
Secrets: MySQL root/admin/app_rw/app_ro/exporter passwords, the app `SECRET_KEY`, the Grafana admin password.
They must live in a cloud secret manager, reach pods, never be in git, images or CI logs, and be rotatable.

## Decision
* Terraform creates **placeholders** `/dv-zhaniya-abuova-4424/*` (SecureString) with `ignore_changes = [value]`.
* `ops/init-secrets.sh` writes random passwords (24+ chars, upper/lower/digit/symbol) once.
* `ops/sync-secrets.sh` (run by the CD job on the node, which has the instance role) reads SSM and creates the
  Kubernetes Secrets through files in a private temp dir (`--from-file`, nothing on the command line).
* The app reads them as files: `DB_PASSWORD_FILE`, `SECRET_KEY_FILE` (secret volume, mode 0400).
* Rotation: `ops/rotate-app-password.sh` → `ALTER USER` in MySQL → new SSM version → sync → rolling restart.

## Alternatives
* External Secrets Operator: automatic refresh, but one more controller on a small node and it needs IAM setup;
  the sync step is allowed by the assignment and is easier to explain.
* Secrets Manager: $0.40/secret/month and the same flow; Parameter Store standard is free.

## Consequences
+ No secret in git/Terraform/images; gitleaks checks the whole history in CI.
− Secrets are refreshed only when the sync runs (every deploy or by hand).
− Kubernetes Secrets are in etcd: k3s runs with `--secrets-encryption`.
