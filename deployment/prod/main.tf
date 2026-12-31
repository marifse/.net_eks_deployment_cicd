provider "aws" {
  access_key = var.AWS_ACCESS_KEY
  secret_key = var.AWS_SECRET_KEY
  region     = var.AWS_REGION
}

terraform {
  backend "s3" {
    bucket = "rbs-proj-terraform-state-prod"
    key    = "terraform-prj-prod.tfstate"
    region = "us-east-1"
  }
}

terraform {
  required_providers {
    #postgresql = {
    #  source = "cyrilgdn/postgresql"
    #  version = "1.19.0"
    #}
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}
