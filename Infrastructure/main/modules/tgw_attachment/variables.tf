### environment definition for tgw_attachment
variable "tgw_id_value" {
  description = "Transit Gateway ID to attach the elements"
  type        = string
}

variable "vpc_id_value" {
  description = "VPC ID to attach at TGW"
}

variable "subnet_ids_value" {
  description = "Subnet IDs to attach at TGW"
}

variable "dns_support_value" {
  description = "If the TGW attachment supports DNS"
}

variable "ipv6_support_value" {
  description = "If the TGW attachment supports IPv6"
}

variable "tgw_vpc_attachment_tags_value" {
  description = "VPC to attach to tgw"
}


### Common variables
variable "all_tags_value" {
  description = "Common tags for all resources"
}
