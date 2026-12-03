variable "table_name" {
  description = "Name of the DynamoDB table"
  type        = string
}

variable "billing_mode" {
  description = "PAY_PER_REQUEST (on-demand) or PROVISIONED"
  type        = string
  default     = "PAY_PER_REQUEST"
}

variable "read_capacity" {
  description = "Provisioned read capacity units; only for billing_mode PROVISIONED"
  type        = number
  default     = null
}

variable "write_capacity" {
  description = "Provisioned write capacity units; only for billing_mode PROVISIONED"
  type        = number
  default     = null
}

variable "hash_key" {
  description = "Partition key attribute name"
  type        = string
}

variable "hash_key_type" {
  description = "Partition key attribute type (S, N or B)"
  type        = string
}

variable "range_key" {
  description = "Sort key attribute name (null for none)"
  type        = string
  default     = null
}

variable "range_key_type" {
  description = "Sort key attribute type (S, N or B). Ignored when range_key is null"
  type        = string
  default     = "S"
}

variable "ttl_attribute" {
  description = "Attribute holding the epoch-seconds expiry for DynamoDB TTL. Empty string disables TTL"
  type        = string
  default     = ""
}

variable "point_in_time_recovery_enabled" {
  description = "Enable point-in-time recovery"
  type        = bool
  default     = true
}

variable "server_side_encryption_enabled" {
  description = "Enable server-side encryption"
  type        = bool
  default     = true
}

variable "kms_key_arn" {
  description = "KMS key ARN for server-side encryption. Defaults to the AWS-owned key when null"
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags to apply to the table"
  type        = map(string)
  default     = {}
}
