variable "create_vpc" {
  default = "true"
}
variable "namevpc" {
  default = "default"
}
variable "vpc_cidr" {
}

#variable "public1_subnet_cidr" {
#}
#variable "public2_subnet_cidr" {
#}

variable "private1_subnet_cidr" {

}
variable "private2_subnet_cidr" {

}
variable "private3_subnet_cidr" {

}

variable "enable_nat_gateway" {
}
variable "enable_vpn_gateway" {
}

variable "tgw_id" {
  default = "default"
}

variable "alb_security_group_id" {
  description = "ALB security group allowed into the default security group on the ALB target ports"
  type        = string
}
variable "alb_target_ports" {
  description = "Ports of the ALB target groups (the ECS container ports)"
  type        = list(number)
}

variable "enable_dns_hostnames" { type = bool }
variable "enable_dns_support" { type = bool }
variable "enable_dhcp_options" { type = bool }
variable "dhcp_options_domain_name" {}
variable "dhcp_options_domain_name_servers" { type = list(string) }


#variable "propagate_public_route_tables_vgw" {
#}
#variable "propagate_private_route_tables_vgw" {
#}
#variable "vgw_amazon_side_asn" {
#  default = "9059"
#}

data "aws_default_tags" "tags" {}
