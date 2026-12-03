output "tgw_id" {
  description = "The ID of the VPC"
  value       = module.tgw_attachment.ec2_transit_gateway_vpc_attachment_ids
}
