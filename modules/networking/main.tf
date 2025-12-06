# ============================================================================
# NETWORKING MODULE - MAIN.TF
# ============================================================================
# This module creates internet connectivity:
# - Internet Gateway (always)
# - NAT Gateways (optional, controlled by enable_nat_gateway flag)
# - Route tables and associations
#
# KEY FEATURE: enable_nat_gateway = true/false
# - true:  Prod setup with NAT Gateways ($97/month for 3 AZs)
# - false: Dev setup without NAT ($0/month)
# ============================================================================

locals {
  name_prefix = "${var.project_name}-${var.environment}"
}

# ============================================================================
# INTERNET GATEWAY
# ============================================================================
# Creates IGW for VPC
# - Region-level resource (not per-AZ)
# - Provides bidirectional internet access for public subnets
# - FREE (no hourly charge)
resource "aws_internet_gateway" "main" {
  vpc_id = var.vpc_id

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-igw"
      Tier = "network"
    }
  )
}


# ============================================================================
# ELASTIC IPs FOR NAT GATEWAYS
# ============================================================================
# Static public IPs for NAT Gateways
# Only created if enable_nat_gateway = true
resource "aws_eip" "nat" {
  count  = var.enable_nat_gateway ? var.az_count : 0
  domain = "vpc"

  # Ensure IGW exists before creating EIP
  # EIPs for NAT need IGW available
  depends_on = [aws_internet_gateway.main]

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-nat-eip-${count.index + 1}"
      AZ   = var.availability_zones[count.index]
      Tier = "network"
    }
  )
}


# ============================================================================
# NAT GATEWAYS
# ============================================================================
# Provides outbound internet access for private subnets
# Only created if enable_nat_gateway = true
# One per AZ for high availability
resource "aws_nat_gateway" "main" {
  count = var.enable_nat_gateway ? var.az_count : 0

  allocation_id = aws_eip.nat[count.index].id
  subnet_id     = var.public_subnet_ids[count.index]

  # Ensure IGW exists before creating NAT Gateway
  depends_on = [aws_internet_gateway.main]

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-nat-gw-${count.index + 1}"
      AZ   = var.availability_zones[count.index]
      Tier = "network"
    }
  )
}


# ============================================================================
# PUBLIC ROUTE TABLE
# ============================================================================
# Shared by all public subnets
# Routes internet traffic (0.0.0.0/0) to Internet Gateway

resource "aws_route_table" "public" {
  vpc_id = var.vpc_id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-public-rt"
      Tier = "public"
    }
  )
}

# Associate public subnets with public route table
resource "aws_route_table_association" "public" {
  count = var.az_count

  subnet_id      = var.public_subnet_ids[count.index]
  route_table_id = aws_route_table.public.id
}



# ============================================================================
# PRIVATE ROUTE TABLES
# ============================================================================
# One per AZ (for NAT Gateway HA)
# Routes internet traffic to NAT Gateway (if enabled)
resource "aws_route_table" "private" {
  count = var.az_count

  vpc_id = var.vpc_id

  # Only add NAT Gateway route if NAT Gateways are enabled
  # Dynamic block: creates route block only if condition is true
  dynamic "route" {
    for_each = var.enable_nat_gateway ? [1] : []

    content {
      cidr_block     = "0.0.0.0/0"
      nat_gateway_id = aws_nat_gateway.main[count.index].id
    }
  }

  tags = merge(
    var.common_tags,
    {
      Name = "${local.name_prefix}-private-rt-${count.index + 1}"
      AZ   = var.availability_zones[count.index]
      Tier = "private"
    }
  )
}


# Associate private subnets with private route tables
resource "aws_route_table_association" "private" {
  count = var.az_count

  subnet_id      = var.private_subnet_ids[count.index]
  route_table_id = aws_route_table.private[count.index].id
}



# Associate database subnets with private route tables
resource "aws_route_table_association" "database" {
  count = var.az_count

  subnet_id      = var.database_subnet_ids[count.index]
  route_table_id = aws_route_table.private[count.index].id
}



