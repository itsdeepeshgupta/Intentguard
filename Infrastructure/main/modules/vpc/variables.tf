variable "name" { type = string }
variable "cidr" { type = string }
variable "public_subnet_name" { type = string }
variable "public_subnet_cidr" { type = string }
variable "internet_gateway_name" { type = string }
variable "public_route_table_name" { type = string }
variable "enable_dns_hostnames" {
  type    = bool
  default = true
}
variable "enable_dns_support" {
  type    = bool
  default = true
}
