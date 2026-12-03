variable "repository_name" {
  description = "Name of the ECR repository"
  type        = string
}

variable "image_tag_mutability" {
  description = "IMMUTABLE or MUTABLE"
  type        = string
  default     = "IMMUTABLE"
}

variable "force_delete" {
  description = "Delete the repository even if it still contains images"
  type        = bool
  default     = false
}

variable "encryption_type" {
  description = "AES256 or KMS"
  type        = string
  default     = "AES256"
}

variable "kms_key_arn" {
  description = "KMS key ARN to use when encryption_type is KMS"
  type        = string
  default     = null
}

variable "repository_policy" {
  description = "Optional JSON repository policy document"
  type        = string
  default     = ""
}

variable "tags" {
  description = "Tags to apply to the repository"
  type        = map(string)
  default     = {}
}
