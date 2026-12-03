##VPC

// Configure AWS VPC, Subnets, and Routes
data "aws_availability_zones" "available" {
  state = "available"
}

#data "aws_vpn_gateway" "vgw_available" {
#  count = var.create_vpc ? 1 : 0
#  amazon_side_asn  = var.vgw_amazon_side_asn 
#}

module "vpc" {
  source = "terraform-aws-modules/vpc/aws"
  count  = var.create_vpc ? 1 : 0
  name   = var.namevpc
  cidr   = var.vpc_cidr
  azs    = [data.aws_availability_zones.available.names[0], data.aws_availability_zones.available.names[1], data.aws_availability_zones.available.names[2]]

  private_subnets                                 = [var.private1_subnet_cidr, var.private2_subnet_cidr, var.private3_subnet_cidr]
  enable_nat_gateway                              = var.enable_nat_gateway
  enable_vpn_gateway                              = var.enable_vpn_gateway
  single_nat_gateway                              = true
  create_igw                                      = false #we dont need igw as we are connecting to tgw
  enable_flow_log                                 = true
  create_flow_log_cloudwatch_log_group            = true
  create_flow_log_cloudwatch_iam_role             = true
  flow_log_max_aggregation_interval               = 60
  flow_log_cloudwatch_log_group_retention_in_days = 30

  enable_dns_hostnames             = var.enable_dns_hostnames
  enable_dns_support               = var.enable_dns_support
  enable_dhcp_options              = var.enable_dhcp_options
  dhcp_options_domain_name         = var.dhcp_options_domain_name
  dhcp_options_domain_name_servers = var.dhcp_options_domain_name_servers
  public_subnet_tags = {

    "public_subnet"  = true
    "private_subnet" = false
  }
  private_subnet_tags = {

    "public_subnet"  = false
    "private_subnet" = true
  }
  manage_default_security_group = true
  default_security_group_ingress = concat([
    {
      description = "Allow all internal TCP and UDP"
      self        = true
    },
    {
      from_port   = 443
      to_port     = 443
      protocol    = "TCP"
      cidr_blocks = "10.0.0.0/8"
    }
    ],
    [for port in distinct(var.alb_target_ports) : {
      description     = "ALB to ECS tasks on ${port}"
      from_port       = port
      to_port         = port
      protocol        = "TCP"
      security_groups = var.alb_security_group_id
    }]
  )

  default_security_group_egress = [{
    cidr_blocks = "0.0.0.0/0"
  }]


}
#### All traffic to tgw #####
#resource "aws_route" "route_table_entry_tgw_private" {
#  for_each = toset(module.vpc[0].private_route_table_ids)
#  route_table_id         = each.key
#  destination_cidr_block = "10.0.0.0/8"
#  transit_gateway_id     = var.tgw_id
#}


resource "aws_route" "route_table_entry_tgw_private_default" {
  count                  = length(module.vpc[0].private_route_table_ids[*])
  route_table_id         = module.vpc[0].private_route_table_ids[count.index]
  destination_cidr_block = "0.0.0.0/0"
  transit_gateway_id     = var.tgw_id
}
