resource "aws_vpc_endpoint" "interface" {
  for_each            = toset(var.interface_services)
  vpc_id              = var.vpc_id
  service_name        = "com.amazonaws.${var.region}.${each.value}"
  vpc_endpoint_type   = var.interface_endpoint_type
  subnet_ids          = var.subnet_ids
  security_group_ids  = var.security_group_ids
  private_dns_enabled = var.private_dns_enabled

  tags = merge(var.tags, { Name = "${var.name}-${format("%02d", index(var.interface_services, each.value) + 1)}" })
}

resource "aws_vpc_endpoint" "gateway" {
  for_each          = toset(var.gateway_services)
  vpc_id            = var.vpc_id
  service_name      = "com.amazonaws.${var.region}.${each.value}"
  vpc_endpoint_type = var.gateway_endpoint_type
  route_table_ids   = var.route_table_ids

  tags = merge(var.tags, { Name = "${var.name}-${format("%02d", length(var.interface_services) + index(var.gateway_services, each.value) + 1)}" })
}
