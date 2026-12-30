terraform {
  # S3 native locking（use_lockfile）を使うため、1.11以上とする
  required_version = ">= 1.11"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = "ap-northeast-1"

  default_tags {
    tags = {
      Project   = "aws-portfolio"
      ManagedBy = "terraform"
    }
  }
}
