# ============================================================================
# DEVELOPMENT ENVIRONMENT
# ============================================================================
# This configuration calls our modules to create dev infrastructure
#
# Dev configuration:
# - 2 Availability Zones (cost savings vs 3)
# - NO NAT Gateways (saves $65/month)
# - Smaller CIDR allocations
#
# Cost: $0/month (all free-tier resources)
# ============================================================================

terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# ============================================================================
# PROVIDER CONFIGURATION
# ============================================================================
provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "VPC-Modular-Lab"
      Environment = "dev"
      ManagedBy   = "Terraform"
      Owner       = var.owner
      CostCenter  = "Learning"
    }
  }
}


# ============================================================================
# VPC MODULE
# ============================================================================
module "vpc" {
  source = "../../modules/vpc"

  project_name = var.project_name
  environment  = "dev"
  az_count     = 2 # Dev: Only 2 AZs for cost savings

  vpc_cidr = var.vpc_cidr

  # Dev: Only need 2 subnets (first 2 from lists)
  public_subnet_cidrs = [
    "10.0.0.0/24", # us-east-1a
    "10.0.1.0/24"  # us-east-1b
  ]

  private_subnet_cidrs = [
    "10.0.16.0/20", # us-east-1a
    "10.0.32.0/20"  # us-east-1b
  ]

  database_subnet_cidrs = [
    "10.0.48.0/27", # us-east-1a
    "10.0.48.32/27" # us-east-1b
  ]

  enable_dns_hostnames = true
  enable_dns_support   = true

  additional_tags = {
    Team = "DevOps"
    Type = "Development"
  }
}


# ============================================================================
# NETWORKING MODULE
# ============================================================================
module "networking" {
  source = "../../modules/networking"

  project_name = var.project_name
  environment  = "dev"

  # Inputs from VPC module
  vpc_id             = module.vpc.vpc_id
  az_count           = 2
  availability_zones = module.vpc.availability_zones

  public_subnet_ids   = module.vpc.public_subnet_ids
  private_subnet_ids  = module.vpc.private_subnet_ids
  database_subnet_ids = module.vpc.database_subnet_ids

  # Dev: NO NAT Gateway to save $65/month
  enable_nat_gateway = false

  common_tags = {
    Project     = var.project_name
    Environment = "dev"
  }
}


# ============================================================================
# DATA SOURCES
# ============================================================================
data "aws_caller_identity" "current" {}
data "aws_region" "current" {}