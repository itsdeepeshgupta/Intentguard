variable "name" {
  description = "Name of the security group (also its Name tag)"
  type        = string
}

variable "description" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "ingress_rules" {
  description = "Inbound rules of this group, keyed by rule name, e.g. { \"app-sg/tcp-443-10-20-0-0-16\" = { security_group = \"app-sg\", port = 443, protocol = \"tcp\", cidr = \"10.20.0.0/16\" } }"
  type = map(object({
    security_group = string
    port           = number
    protocol       = string
    cidr           = string
  }))
  default = {}
}

variable "allow_all_egress" {
  type    = bool
  default = true
}

variable "tags" {
  type    = map(string)
  default = {}
}
