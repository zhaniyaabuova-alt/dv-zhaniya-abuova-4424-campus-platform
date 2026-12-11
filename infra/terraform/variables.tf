variable "prefix" {
  description = "resource_prefix from my variant. Every resource name starts with it."
  type        = string
  default     = "dv-zhaniya-abuova-4424"
}

variable "owner" {
  description = "Owner tag."
  type        = string
  default     = "Zhaniya Abuova s23068299"
}

variable "region" {
  description = "AWS Academy Learner Lab allows us-east-1."
  type        = string
  default     = "us-east-1"
}

variable "vpc_cidr" {
  description = "vpc_cidr from my variant."
  type        = string
  default     = "10.194.0.0/16"
}

variable "public_subnet_cidr" {
  description = "Public subnet: the k3s node with the ingress (Traefik)."
  type        = string
  default     = "10.194.1.0/24"
}

variable "private_subnet_cidr" {
  description = "Private subnet: no route to the internet. Reserved for a DB VM / 2nd node."
  type        = string
  default     = "10.194.2.0/24"
}

variable "my_ip_cidr" {
  description = "My laptop IP for SSH, e.g. 203.0.113.10/32. Set in terraform.tfvars (not committed)."
  type        = string
}

variable "instance_type" {
  description = "k3s + MySQL + Prometheus/Grafana + Fluent Bit need more than 4 GB RAM."
  type        = string
  default     = "t3.large"
}

variable "key_name" {
  description = "Learner Lab key pair. SSH only from my_ip_cidr."
  type        = string
  default     = "vockey"
}

variable "instance_profile" {
  description = "Learner Lab does not allow creating IAM roles, so the node uses LabInstanceProfile."
  type        = string
  default     = "LabInstanceProfile"
}

variable "github_repo" {
  description = "Public repo cloned to /opt/campus by user data."
  type        = string
  default     = "https://github.com/zhaniyaabuova-alt/dv-zhaniya-abuova-4424-campus-platform.git"
}

variable "backup_retention_days" {
  description = "backup_retention_days from my variant: lifecycle rule on the backup bucket."
  type        = number
  default     = 30
}

variable "log_retention_days" {
  description = "CloudWatch Logs retention for pod logs."
  type        = number
  default     = 7
}
