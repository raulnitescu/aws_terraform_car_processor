##############################
# Environment Variables
##############################

variable "project" {
  type        = string
  default     = "vin"
  description = "Project name prefix"
}

variable "env" {
  type        = string
  default     = "916"
  description = "Environment identifier"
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
    Project = var.project
    Env     = var.env
  }
}
