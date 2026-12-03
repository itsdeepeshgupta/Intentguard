output "vpc_id" {
  description = "The ID of the VPC"
  value       = var.create_vpc ? module.vpc[0].vpc_id : null
}

locals {
  # Ids for multiple sets of EC2 instances, merged together
  vpc_name = var.create_vpc ? module.vpc[0].name : var.namevpc
}

output "vpc_name" {
  description = "The name of the VPC"
  value       = var.create_vpc ? module.vpc[0].name : var.namevpc
}


output "private_subnets" {
  description = "List of IDs of public subnets"
  value       = module.vpc[0].private_subnets
}

output "default_security_group" {
  description = "default security group of vpc"
  value       = var.create_vpc ? module.vpc[0].default_security_group_id : null
}

output "vpc_definitions_value_main" {
  description = "Map required to create TGW Attachment for VPC"
  value = {
    "${module.vpc[0].name}" = {
      name                                            = module.vpc[0].name
      vpc_id                                          = module.vpc[0].vpc_id
      subnets                                         = module.vpc[0].private_subnets
      dns_support                                     = true
      ipv6_support                                    = false
      transit_gateway_default_route_table_association = false
      transit_gateway_default_route_table_propagation = false
      tgw_vpc_attachment_tags = {
        Name = "${module.vpc[0].name}"
      }
    }
  }
}
