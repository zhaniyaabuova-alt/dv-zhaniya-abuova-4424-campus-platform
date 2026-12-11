# Accepted security exceptions

## Trivy: vulnerabilities without a fix (ignore-unfixed: true)

- Date: 2026-12-10
- Found: 47 HIGH, 0 CRITICAL in Debian system packages of the base image (PR #4).
- Reason: no fixed version was available, so we cannot upgrade these packages.
- Risk: the vulnerabilities are still in the image. The app runs as a non-root user, which lowers the risk.
- Review: rebuild the image regularly. Trivy blocks the PR as soon as a fix is available.

## IaC scan (Checkov): skipped checks

The `iac` job runs `checkov --config-file .checkov.yaml` on `infra/terraform` and `k8s` and fails on any
finding. These checks are skipped on purpose (the list with short reasons is in `.checkov.yaml`):

| Check | Why accepted |
|---|---|
| CKV_AWS_337, CKV_AWS_158 | AWS-managed KMS keys instead of customer CMKs ($1/key/month); data is still encrypted |
| CKV_AWS_338 | Log retention is 7 days on purpose (ADR 0002) |
| CKV2_AWS_11 | VPC flow logs need a service role; Learner Lab cannot create IAM roles |
| CKV_AWS_18, CKV_AWS_144, CKV2_AWS_62 | S3 access logs / replication / events: extra buckets and cost, not needed |
| CKV_AWS_260 | Port 80 is the public ingress by design |
| CKV_AWS_394 | Only the first AZ is used |
| CKV_AWS_300, CKV2_AWS_6, CKV_AWS_21, CKV_AWS_145 | False positives: Checkov does not follow `for_each`; the lifecycle, public access block, versioning and KMS encryption are configured |
| CKV_K8S_14, CKV_K8S_43 | Image is a placeholder in git; deploys use immutable SHA/semver tags |
| CKV_K8S_15 | `IfNotPresent` with immutable tags; pods must restart after a lab restart even if the ECR token expired |
| CKV_K8S_22, CKV_K8S_35, CKV_K8S_40 | Official MySQL / mysqld-exporter images: writable root FS, passwords from env, uid 999 |
| CKV2_K8S_6 | NetworkPolicy is applied to MySQL (the sensitive part); app pods must be reached by Traefik and Prometheus |
