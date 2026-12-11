# Secret PLACEHOLDERS in SSM Parameter Store (SecureString, standard tier = no extra cost).
# Terraform only creates the parameter. The real value is set outside Terraform by
# ops/init-secrets.sh, and Terraform ignores later changes, so no real secret is
# ever in .tf files or in the plan.

locals {
  secret_names = [
    "mysql-root-password",
    "mysql-admin-password",
    "mysql-app-rw-password",
    "mysql-app-ro-password",
    "mysql-exporter-password",
    "app-secret-key",
    "grafana-admin-password",
  ]
}

resource "aws_ssm_parameter" "secret" {
  for_each    = toset(local.secret_names)
  name        = "/${var.prefix}/${each.value}"
  description = "Managed outside Terraform (ops/init-secrets.sh)"
  type        = "SecureString"
  value       = "placeholder-set-by-ops-init-secrets"

  lifecycle {
    ignore_changes = [value]
  }
}
