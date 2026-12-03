#resource "aws_ram_resource_share_accepter" "accept_ram" {
#  share_arn = var.ram_resource_share_arn_value
#}
data "aws_ram_resource_share" "tgw_emea" {
  name           = var.ram_resource_share_arn_value
  resource_owner = "OTHER-ACCOUNTS"
}
