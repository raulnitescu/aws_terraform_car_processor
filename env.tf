##############################
# Environment Variables
##############################

variable "project_name" {
  type        = string
  default     = "vehicle-data-pipeline"
  description = "Prefix used to name project resources"
}

variable "environment" {
  type        = string
  default     = "dev"
  description = "Deployment environment"
}

variable "region" {
  type        = string
  default     = "eu-central-1"
  description = "AWS region"
}


##############################
# Common Tags
##############################
locals {
  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}
