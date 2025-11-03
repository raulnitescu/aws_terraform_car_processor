terraform {
  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.12.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "2.7.1"
    }
  }
}

provider "aws" {
  region = "eu-central-1"

  # -----------------------------
  # Default tags applied to all resources
  # -----------------------------
  default_tags {
    tags = {
      "Name"  = "ACN-INTERNSHIP"
      "Owner" = "Nitescu Raul"
    }
  }
}

provider "archive" {}
