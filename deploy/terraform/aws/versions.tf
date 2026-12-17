terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # The bucket is created by ../bootstrap and passed in when initializing:
  #   terraform init -backend-config="bucket=<state_bucket>"
  backend "s3" {
    key          = "pulsewatch/aws.tfstate"
    region       = "eu-central-1"
    encrypt      = true
    use_lockfile = true
  }
}