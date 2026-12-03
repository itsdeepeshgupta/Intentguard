variable "bucket_name" {
  description = "Name of the S3 bucket (globally unique)"
  type        = string
}

variable "force_destroy" {
  description = "Allow the bucket to be deleted while it still contains objects"
  type        = bool
}

variable "versioning_status" {
  description = "Enabled or Suspended"
  type        = string
}

variable "block_public_access" {
  description = "true blocks all public access to the bucket (recommended); false allows public access"
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags to apply to the bucket"
  type        = map(string)
}
