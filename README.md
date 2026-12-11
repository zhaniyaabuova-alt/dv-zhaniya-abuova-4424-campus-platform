# Language exchange — dv-zhaniya-abuova-4424

CSS4003 DevOps 2 final project **“My Service in Production”** by **Zhaniya Abuova (s23068299)**.

The app is the course `campus-app` (FastAPI) themed as **Language exchange**: students post language-exchange
offers (for example “Kazakh ↔ English, Tuesday evenings”). The project is the platform around the app:
AWS network, k3s, self-hosted MySQL with roles and backups, secrets in SSM Parameter Store, security gates,
Prometheus/Grafana, Fluent Bit → CloudWatch Logs, GitHub Actions CI/CD and Terraform.

| | |
|---|---|
| Live URL (while the lab is running) | `http://<elastic-ip>/` (from `terraform output node_public_ip`) |
| Grafana | `http://grafana.<elastic-ip>.nip.io` (dashboard “dv-zhaniya-abuova-4424 · Language exchange · RED”) |
| Logs | CloudWatch Logs group `/dv-zhaniya-abuova-4424/k8s` |
| Demo video | _link added after recording_ |
| Report | `docs/report.pdf` |

## My variant

| Field | Value | Where it is applied |
|---|---|---|
| theme | Language exchange | `k8s/app/configmap.yaml` (`APP_NAME`), README title |
| resource_prefix | dv-zhaniya-abuova-4424 | `infra/terraform/variables.tf`, every k8s name, namespace |
| vpc_cidr | 10.194.0.0/16 | `infra/terraform/variables.tf` (public 10.194.1.0/24, private 10.194.2.0/24) |
| db_engine | mysql (self-hosted) | `k8s/mysql/statefulset.yaml` (MySQL 8.4 StatefulSet + PVC) |
| clickhouse_required | no | — |
| cluster | k3s-1-node | `infra/terraform/user_data.sh.tftpl` |
| logging_stack | cloud-logging-fluentbit | `monitoring/fluent-bit-values.yaml` |
| password_min_length | 15 | `k8s/mysql/01-init.sh` (validate_password), `PASSWORD_MIN_LENGTH` in configmap and CI |
| password_require_symbol | yes | `validate_password.special_char_count = 1`, `ops/check-password-policy.sh` |
| hpa_cpu_target | 70 % | `k8s/app/hpa.yaml` |
| alert_error_rate_pct | 4 % | `k8s/monitoring/prometheus-rules.yaml` (`CampusHighErrorRate`) |
| alert_p95_ms | 400 ms | `k8s/monitoring/prometheus-rules.yaml` (`CampusHighLatencyP95`) |
| backup_cron_utc | 36 2 * * * | `ops/systemd/dv-zhaniya-abuova-4424-backup.timer` (`OnCalendar=*-*-* 02:36:00 UTC`) |
| backup_retention_days | 30 | `infra/terraform/registry_storage.tf` (S3 lifecycle rule) |

## Architecture

```mermaid
flowchart LR
  user([Users]) -->|HTTP 80| eip[Elastic IP]
  subgraph aws[AWS us-east-1 · VPC 10.194.0.0/16]
    subgraph pub[Public subnet 10.194.1.0/24]
      subgraph node[EC2 t3.large · k3s-1-node · LabInstanceProfile]
        traefik[Traefik ingress]
        subgraph ns[namespace dv-zhaniya-abuova-4424]
          app1[app pod 1]
          app2[app pod 2]
          hpa{{HPA 70% CPU}}
          mysql[(MySQL 8.4 StatefulSet + PVC<br/>ClusterIP only)]
          exp[mysqld-exporter]
        end
        subgraph mon[namespace monitoring]
          prom[Prometheus + Alertmanager]
          graf[Grafana]
        end
        fb[Fluent Bit DaemonSet]
        runner[GitHub self-hosted runner]
        timer[systemd timer 02:36 UTC<br/>ops/backup.sh]
      end
    end
    priv[Private subnet 10.194.2.0/24<br/>no internet route]
    ecr[(ECR dv-zhaniya-abuova-4424/campus-app<br/>SHA + semver tags)]
    ssm[(SSM Parameter Store<br/>SecureString)]
    s3b[(S3 backups · 30-day lifecycle)]
    s3u[(S3 uploads)]
    cw[(CloudWatch Logs · 7 days)]
  end
  eip --> traefik --> app1 & app2
  app1 & app2 --> mysql
  app1 & app2 --> s3u
  exp --> mysql
  prom --> app1 & app2 & exp
  graf --> prom
  fb --> cw
  timer --> mysql
  timer --> s3b
  runner -->|build/push| ecr
  runner -->|sync-secrets| ssm
  gh[GitHub Actions<br/>PR checks + gates] -.-> runner
```

**Public:** only TCP 80/443 (Traefik) from anywhere and SSH 22 from my IP. **Private:** MySQL has only a ClusterIP
Service and a NetworkPolicy, so it cannot be reached from the internet. The private subnet has no route to the
internet and is reserved for a second node / DB VM. No NAT gateway and no load balancer (cost, see ADR 0001).

## Repository layout

```
app/                    FastAPI app (from the template)
infra/terraform/        VPC, subnets, SG, EC2 + k3s bootstrap, EIP, ECR, S3, SSM placeholders, CloudWatch group
k8s/                    Kustomize: namespace, app (Deployment, Service, Ingress, HPA, PDB), mysql (StatefulSet, NetworkPolicy)
k8s/monitoring/         ServiceMonitors, alert rules, mysqld-exporter, Grafana dashboard JSON
monitoring/             Helm values: kube-prometheus-stack, fluent-bit
ops/                    backup, restore, healthcheck, secrets, deploy, rollback helpers (all `set -euo pipefail`)
.github/workflows/      ci, security (gitleaks, trivy-image, pip-audit, iac, password-policy), cd, release, rollback
docs/adr/               architecture decisions
```

## Deploy from zero

On the laptop (AWS credentials from Learner Lab → AWS Details):

```bash
cd infra/terraform
cp terraform.tfvars.example terraform.tfvars      # put your IP: curl -s https://checkip.amazonaws.com
terraform init && terraform apply
cd ../.. && ops/init-secrets.sh                   # strong passwords into SSM (once)
ssh -i ~/.ssh/labsuser.pem ubuntu@$(terraform -chdir=infra/terraform output -raw node_public_ip)
```

On the node (`/opt/campus` is cloned by user data):

```bash
cd /opt/campus && git pull
ops/sync-secrets.sh                               # SSM -> Kubernetes Secrets
ops/build-push.sh $(git rev-parse --short=7 HEAD)
ops/deploy.sh $(git rev-parse --short=7 HEAD)
ops/install-monitoring.sh <elastic-ip>
ops/install-logging.sh
sudo ops/install-backup-timer.sh
ops/healthcheck.sh
```

After that every merge to `main` deploys automatically (workflow `cd`), and every `v*` tag deploys to `prod`
after approval (workflow `release`).

## Roll back

* One workflow run: **Actions → rollback → Run workflow → `image_tag` = previous version** (e.g. `v0.2.0`).
* Or one command on the node: `kubectl -n dv-zhaniya-abuova-4424 rollout undo deploy/dv-zhaniya-abuova-4424-app`
* Or redeploy any tag: `ops/deploy.sh v0.2.0`

## Operations

| Task | Command (on the node) |
|---|---|
| Backup now | `ops/backup.sh` |
| Restore latest | `ops/restore.sh` |
| Health | `ops/healthcheck.sh http://127.0.0.1` |
| Rotate app DB password | `ops/rotate-app-password.sh` |
| Prove DB roles | `ops/db-roles-test.sh` |
| Load test (HPA) | `ops/load.sh http://127.0.0.1/ 180 50` |

## Troubleshooting: the app is down

```bash
ops/healthcheck.sh http://127.0.0.1                       # what exactly fails
kubectl -n dv-zhaniya-abuova-4424 get pods -o wide         # CrashLoopBackOff? Pending? ImagePullBackOff?
kubectl -n dv-zhaniya-abuova-4424 describe pod <pod>       # events: probes, OOMKilled, image pull
kubectl -n dv-zhaniya-abuova-4424 logs deploy/dv-zhaniya-abuova-4424-app --tail=50
kubectl -n dv-zhaniya-abuova-4424 logs dv-zhaniya-abuova-4424-mysql-0 --tail=50
curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1/readyz   # 503 = DB or S3 not reachable
sudo ss -tlnp | grep -E ':80|:443|:6443'                   # is Traefik / k3s listening
sudo journalctl -u k3s --since "15 min ago" | tail -50      # k3s itself
free -m; df -h /                                           # memory / disk
ops/deploy.sh <tag>   # ImagePullBackOff after a lab restart: refreshes the ECR pull secret
```

## Decisions and cost

* [ADR 0001 k3s single node](docs/adr/0001-k3s-single-node.md) ·
  [0002 Fluent Bit to CloudWatch](docs/adr/0002-logging-fluentbit-cloudwatch.md) ·
  [0003 secrets SSM + sync](docs/adr/0003-secrets-ssm-sync.md) ·
  [0004 backups](docs/adr/0004-backups-s3-systemd-timer.md) ·
  [0005 self-hosted runner](docs/adr/0005-cicd-self-hosted-runner.md)
* [Cost estimate and teardown](docs/cost.md) · [Security exceptions](docs/security-exceptions.md) · [CHANGELOG](CHANGELOG.md)

## Local development

```bash
cp .env.example .env
docker compose --profile mysql up --build     # app on http://localhost:8000
```
