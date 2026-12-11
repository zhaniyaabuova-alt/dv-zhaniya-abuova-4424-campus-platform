# Cost estimate and teardown

Region us-east-1, prices from the AWS pricing pages (checked 2026-12-11). AWS Pricing Calculator estimate:
_add the calculator share link here_.

| Resource | Size | Price | Per month (24/7) | Per lab day (5 h) |
|---|---|---|---|---|
| EC2 t3.large (k3s node) | 2 vCPU, 8 GB | $0.0832/h | $60.74 | $0.42 |
| EBS gp3 root | 30 GB | $0.08/GB-month | $2.40 | $0.02 |
| Elastic IP (public IPv4) | 1 | $0.005/h | $3.65 | $0.03 |
| EC2 detailed monitoring | 1 instance | ~$2.10/month | $2.10 | $0.01 |
| ECR | ~1 GB of images | $0.10/GB-month | $0.10 | – |
| S3 backups + uploads | < 1 GB | $0.023/GB-month | $0.05 | – |
| CloudWatch Logs | ~1 GB ingest, 7 days | $0.50/GB ingest | $0.50 | $0.05 |
| SSM Parameter Store standard | 7 params | free | $0 | $0 |
| NAT gateway / load balancer | none | — | $0 | $0 |
| **Total** | | | **≈ $69.5** | **≈ $0.55** |

Savings I chose: no NAT gateway (−$32/month), no ALB (−$16/month), no EKS (−$73/month), k3s ingress instead,
SSM instead of Secrets Manager (−$2.80/month). A cheaper option is t3.medium (4 GB) without Grafana in the
cluster (≈ $30/month), but then monitoring does not fit in memory.

## Teardown

```bash
cd infra/terraform && terraform destroy     # VPC, EC2, EIP, ECR (force_delete), S3 (force_destroy), SSM, log group
```
Proof: `terraform destroy` output in the report (section 13/15). After the defence: destroy again and check
EC2 → Volumes / Snapshots and Elastic IPs are empty.
