module "tgw_attachment" {
  source     = "terraform-aws-modules/transit-gateway/aws"
  version    = "2.8.0"
  create_tgw = false
  share_tgw  = false
  vpc_attachments = {
    vpc = {
      tgw_id                                          = var.tgw_id_value
      vpc_id                                          = var.vpc_id_value
      subnet_ids                                      = var.subnet_ids_value
      dns_support                                     = var.dns_support_value
      ipv6_support                                    = var.ipv6_support_value
      transit_gateway_default_route_table_association = false
      transit_gateway_default_route_table_propagation = false
    }
  }
  tgw_tags                = var.all_tags_value
  tgw_vpc_attachment_tags = var.tgw_vpc_attachment_tags_value
}
