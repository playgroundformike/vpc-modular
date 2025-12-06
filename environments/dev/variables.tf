# ============================================================================
# DEV ENVIRONMENT - VARIABLES
# ============================================================================

variable "aws_region" {
  description = "AWS region for dev environment"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project name"
  type        = string
  default     = "vpc-modular"
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "owner" {
  description = "Owner of the resources"
  type        = string
  default     = "M"
}