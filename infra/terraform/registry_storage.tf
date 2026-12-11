data "aws_caller_identity" "current" {}

# ---------- Container registry ----------
resource "aws_ecr_repository" "app" {
  name                 = "${var.prefix}/campus-app"
  image_tag_mutability = "IMMUTABLE" # a SHA or semver tag can never be overwritten
  force_delete         = true

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "KMS"
  }
}

resource "aws_ecr_lifecycle_policy" "app" {
  repository = aws_ecr_repository.app.name
  policy = jsonencode({
    rules = [{
      rulePriority = 1
      description  = "Keep the last 30 images"
      selection    = { tagStatus = "any", countType = "imageCountMoreThan", countNumber = 30 }
      action       = { type = "expire" }
    }]
  })
}

# ---------- Object storage ----------
# Learner Lab's service control policy denies s3:GetBucketObjectLockConfiguration, which the
# aws_s3_bucket resource always reads, so terraform apply fails on it. Workaround: the bucket itself
# is created/deleted by the AWS CLI inside Terraform (terraform_data), and every bucket setting
# (public access block, encryption, lifecycle) is still a normal Terraform resource.
locals {
  buckets = {
    backups = "${var.prefix}-backups"
    uploads = "${var.prefix}-uploads"
  }
}

resource "terraform_data" "bucket" {
  for_each = local.buckets
  input    = each.value

  provisioner "local-exec" {
    command = "aws s3api head-bucket --bucket ${self.input} 2>/dev/null || aws s3api create-bucket --bucket ${self.input} --region us-east-1"
  }

  # terraform destroy: delete all objects and the bucket
  provisioner "local-exec" {
    when    = destroy
    command = "aws s3 rb s3://${self.input} --force"
  }
}

resource "aws_s3_bucket_public_access_block" "this" {
  for_each                = local.buckets
  bucket                  = terraform_data.bucket[each.key].output
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  for_each = local.buckets
  bucket   = terraform_data.bucket[each.key].output
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "aws:kms"
    }
    bucket_key_enabled = true
  }
}

# backup_retention_days = 30: old MySQL dumps expire automatically.
resource "aws_s3_bucket_lifecycle_configuration" "backups" {
  bucket = terraform_data.bucket["backups"].output

  rule {
    id     = "expire-mysql-backups-after-${var.backup_retention_days}-days"
    status = "Enabled"
    filter {
      prefix = "mysql/"
    }
    expiration {
      days = var.backup_retention_days
    }
    abort_incomplete_multipart_upload {
      days_after_initiation = 1
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "uploads" {
  bucket = terraform_data.bucket["uploads"].output

  rule {
    id     = "cleanup-incomplete-uploads"
    status = "Enabled"
    filter {}
    abort_incomplete_multipart_upload {
      days_after_initiation = 1
    }
  }
}

# ---------- Central logs (logging_stack: cloud-logging-fluentbit) ----------
resource "aws_cloudwatch_log_group" "k8s" {
  name              = "/${var.prefix}/k8s"
  retention_in_days = var.log_retention_days
}
