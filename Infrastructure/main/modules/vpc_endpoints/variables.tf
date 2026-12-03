variable "name" {
  description = "Name prefix for the endpoints; a 2-digit number is appended (e.g. agentic-resolver-vpc-endpoint -> ...-01)"
  type        = string
}

variable "vpc_id" {
  description = "VPC the endpoints are created in"
  type        = string
}

variable "subnet_ids" {
  description = "Subnets the interface endpoints are placed in"
  type        = list(string)
}

variable "interface_services" {
  description = "Service name suffixes for interface endpoints, e.g. [\"ecr.api\", \"ecr.dkr\", \"logs\"]"
  type        = list(string)
}

variable "private_dns_enabled" {
  description = "Enable private DNS on interface endpoints so default service hostnames resolve privately"
  type        = bool
}

variable "tags" {
  description = "Tags to apply to endpoint resources"
  type        = map(string)
}

variable "interface_endpoint_type" {
  type = string
}

variable "security_group_ids" {
  description = "Security groups attached to the interface endpoints (must allow 443 from the clients)"
  type        = list(string)
}

variable "region" {
  description = "AWS region of the service endpoints"
  type        = string
}

variable "gateway_services" {
  description = "Service name suffixes for gateway endpoints, e.g. [\"dynamodb\"]"
  type        = list(string)
}

variable "route_table_ids" {
  description = "Route tables the gateway endpoints add their routes to; empty means no association and no routes"
  type        = list(string)
}

variable "gateway_endpoint_type" {
  type = string
}
