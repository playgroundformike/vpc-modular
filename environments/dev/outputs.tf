# ============================================================================
# DEV ENVIRONMENT - OUTPUTS
# ============================================================================

# VPC Outputs
output "vpc_id" {
  description = "VPC ID"
  value       = module.vpc.vpc_id
}

output "vpc_cidr" {
  description = "VPC CIDR block"
  value       = module.vpc.vpc_cidr
}

# Subnet Outputs
output "public_subnet_ids" {
  description = "Public subnet IDs"
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Private subnet IDs"
  value       = module.vpc.private_subnet_ids
}

output "database_subnet_ids" {
  description = "Database subnet IDs"
  value       = module.vpc.database_subnet_ids
}

# Networking Outputs
output "internet_gateway_id" {
  description = "Internet Gateway ID"
  value       = module.networking.internet_gateway_id
}

output "nat_gateway_ids" {
  description = "NAT Gateway IDs (empty in dev)"
  value       = module.networking.nat_gateway_ids
}

output "public_route_table_id" {
  description = "Public route table ID"
  value       = module.networking.public_route_table_id
}

output "private_route_table_ids" {
  description = "Private route table IDs"
  value       = module.networking.private_route_table_ids
}


# Summary Outputs
output "dev_summary" {
  description = "Complete dev environment summary"
  value = {
    account_id  = data.aws_caller_identity.current.account_id
    region      = data.aws_region.current.name
    environment = "dev"

    vpc = {
      id   = module.vpc.vpc_id
      cidr = module.vpc.vpc_cidr
      azs  = module.vpc.availability_zones
    }

    subnets = {
      public_count   = length(module.vpc.public_subnet_ids)
      private_count  = length(module.vpc.private_subnet_ids)
      database_count = length(module.vpc.database_subnet_ids)
    }

    networking = {
      internet_gateway    = module.networking.internet_gateway_id
      nat_gateway_count   = length(module.networking.nat_gateway_ids)
      nat_gateway_enabled = false
    }

    cost = {
      monthly_base = "$0"
      notes        = "No NAT Gateways in dev for cost savings"
    }
  }
}