# 0005. CI/CD: GitHub-hosted CI + self-hosted runner on the node for CD

Status: accepted · Date: 2026-12-11

## Context
Learner Lab cannot create the IAM role that GitHub OIDC needs. Long-lived AWS keys in GitHub are not allowed.

## Decision
* PR checks (lint, tests, gitleaks, Trivy, pip-audit, Checkov, password policy) run on GitHub-hosted runners
  and are required by branch protection.
* Deploy jobs (`cd`, `release`, `rollback`) run on a **self-hosted runner on the k3s node**. It gets AWS
  credentials from `LabInstanceProfile` (temporary, rotated by AWS) and talks to k3s locally. No cloud keys
  are stored in GitHub.
* Deploy jobs start only on `push` to `main`, on `v*` tags, or by `workflow_dispatch` (people with write access),
  never on `pull_request`, so code from forks cannot run on my node.
* `prod` is a GitHub Environment with me as required reviewer.

## Consequences
+ No long-lived keys. + Fast deploys (image built where it runs, amd64).
− The runner shares the node with the app; if the node is down, deploys wait.
