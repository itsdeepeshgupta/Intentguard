variable "name" {
  description = "Name of the load balancer"
  type        = string
}

variable "internal" {
  description = "Internal (private) load balancer"
  type        = bool
}

variable "vpc_id" {
  type = string
}

variable "subnet_ids" {
  description = "Subnets the load balancer is placed in (at least two AZs)"
  type        = list(string)
}

variable "security_group_ids" {
  description = "Security groups attached to the load balancer"
  type        = list(string)
}

variable "listener_port" {
  type = number
}

variable "listener_protocol" {
  type = string
}

variable "certificate_arn" {
  description = "ACM certificate ARN, required when listener_protocol is HTTPS; null otherwise"
  type        = string
}

variable "ssl_policy" {
  description = "TLS policy of an HTTPS listener; ignored for HTTP"
  type        = string
  default     = null
}

variable "enable_deletion_protection" {
  type = bool
}

variable "target_groups" {
  description = "Target groups keyed by a short name (e.g. frontend, backend)"
  type = map(object({
    name                 = string
    port                 = number
    protocol             = string
    health_check_path    = string
    health_check_matcher = string
  }))
}

variable "default_target_group" {
  description = "Key of target_groups that receives traffic matching no rule"
  type        = string
}

variable "path_rules" {
  description = "Path-based listener rules keyed by name"
  type = map(object({
    priority     = number
    target_group = string
    paths        = list(string)
  }))
}

variable "tags" {
  type = map(string)
}
