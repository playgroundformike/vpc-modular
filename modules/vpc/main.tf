# ============================================================================
# VPC MODULE - MAIN.TF
# ============================================================================
# This module creates VPC foundation:
# - VPC
# - Public/Private/Database subnets
# - RDS DB subnet group
#
# This module is REUSABLE - can be called from any environment
# ============================================================================

# ============================================================================
# DATA SOURCES
# ============================================================================
# Query AWS for available AZs in current region
data "aws_availability_zones" "available" {
  state = "available"
}

# ============================================================================
# LOCALS
# ============================================================================
locals {
  # Name prefix for all resources: "project-environment"
  # Example: "vpc-modular-dev"
  name_prefix = "${var.project_name}-${var.environment}"

  # Common tags applied to ALL resources in this module
  common_tags = {
    Terraform   = "true"
    Project     = var.project_name
    Environment = var.environment
    Module      = "vpc"
  }

  # Select first N availability zones dynamically
  # Example: If az_count = 2, selects ["us-east-1a", "us-east-1b"]
  azs = slice(data.aws_availability_zones.available.names, 0, var.az_count)
}




# ============================================================================
# VPC
# ============================================================================
# Creates the VPC with DNS settings enabled
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = var.enable_dns_hostnames
  enable_dns_support   = var.enable_dns_support

  tags = merge(
    local.common_tags,
    var.additional_tags,
    {
      Name       = "${local.name_prefix}-vpc"
      Tier       = "network"
      Compliance = "NIST-800-53"
    }
  )
}

# ============================================================================
# PUBLIC SUBNETS
# ============================================================================
# Creates public subnets (one per AZ)
# Public = will have route to Internet Gateway (added by networking module)
resource "aws_subnet" "public" {
  count = var.az_count

  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = local.azs[count.index]
  map_public_ip_on_launch = true

  tags = merge(
    local.common_tags,
    var.additional_tags,
    {
      Name = "${local.name_prefix}-public-subnet-${count.index + 1}"
      AZ   = local.azs[count.index]
      Tier = "public"
    }
  )
}

# ============================================================================
# PRIVATE SUBNETS
# ============================================================================
# Creates private subnets (one per AZ)
# Private = will have route to NAT Gateway (added by networking module)
resource "aws_subnet" "private" {
  count = var.az_count

  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.private_subnet_cidrs[count.index]
  availability_zone       = local.azs[count.index]
  map_public_ip_on_launch = false

  tags = merge(
    local.common_tags,
    var.additional_tags,
    {
      Name = "${local.name_prefix}-private-subnet-${count.index + 1}"
      AZ   = local.azs[count.index]
      Tier = "application"
    }
  )
}

# ============================================================================
# DATABASE SUBNETS
# ============================================================================
# Creates database subnets (one per AZ)
# Smaller than private subnets - databases don't scale horizontally as much

resource "aws_subnet" "database" {
  count = var.az_count

  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.database_subnet_cidrs[count.index]
  availability_zone       = local.azs[count.index]
  map_public_ip_on_launch = false

  tags = merge(
    local.common_tags,
    var.additional_tags,
    {
      Name         = "${local.name_prefix}-database-subnet-${count.index + 1}"
      AZ           = local.azs[count.index]
      Tier         = "data"
      DatabaseTier = "true"
    }
  )
}

# ============================================================================
# RDS DB SUBNET GROUP
# ============================================================================
# Required for RDS Multi-AZ deployments
# Tells RDS which subnets to use for primary/standby placement
resource "aws_db_subnet_group" "main" {
  name       = "${local.name_prefix}-db-subnet-group"
  subnet_ids = aws_subnet.database[*].id

  tags = merge(
    local.common_tags,
    var.additional_tags,
    {
      Name = "${local.name_prefix}-db-subnet-group"
      Tier = "data"
    }
  )
}