terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.80"
    }
  }

  # State is local (terraform.tfstate) and ignored by .gitignore.
  # It is never committed because it can contain secrets.
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project = var.prefix
      Owner   = var.owner
      Course  = "CSS4003"
    }
  }
}
