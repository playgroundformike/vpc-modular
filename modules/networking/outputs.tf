# ============================================================================
# NETWORKING MODULE - OUTPUTS
# ============================================================================

output "internet_gateway_id" {
  description = "ID of the Internet Gateway"
  value       = aws_internet_gateway.main.id
}

output "nat_gateway_ids" {
  description = "List of NAT Gateway IDs (empty if enable_nat_gateway=false)"
  value       = aws_nat_gateway.main[*].id
}

output "nat_gateway_public_ips" {
  description = "List of NAT Gateway public IPs (empty if enable_nat_gateway=false)"
  value       = aws_eip.nat[*].public_ip
}

output "public_route_table_id" {
  description = "ID of the public route table"
  value       = aws_route_table.public.id
}

output "private_route_table_ids" {
  description = "List of private route table IDs"
  value       = aws_route_table.private[*].id
}

# Summary output
output "summary" {
  description = "Summary of networking module outputs"
  value = {
    internet_gateway_id = aws_internet_gateway.main.id
    nat_gateway_count   = length(aws_nat_gateway.main)
    nat_gateway_ips     = aws_eip.nat[*].public_ip
    route_tables = {
      public  = 1
      private = length(aws_route_table.private)
    }
    nat_gateway_enabled = var.enable_nat_gateway
    estimated_cost      = var.enable_nat_gateway ? "$${var.az_count * 32.40}/month" : "$0/month"
  }
}