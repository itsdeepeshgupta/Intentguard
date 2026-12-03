variable "secret_name" {
  description = "Name of the secret"
  type        = string
}

variable "description" {
  description = "Description of the secret"
  type        = string
  default     = ""
}

variable "kms_key_id" {
  description = "KMS key ID/ARN used to encrypt the secret. Defaults to the account's aws/secretsmanager key"
  type        = string
  default     = null
}

variable "recovery_window_in_days" {
  description = "Number of days AWS waits before permanently deleting the secret"
  type        = number
  default     = 30
}

variable "secret_string" {
  description = "Plaintext secret value. Mutually exclusive with secret_key_value"
  type        = string
  default     = null
  sensitive   = true
}

variable "secret_key_value" {
  description = "Map of key/value pairs stored as a JSON secret. Mutually exclusive with secret_string"
  type        = map(string)
  default     = null
  sensitive   = true
}

variable "tags" {
  description = "Tags to apply to the secret"
  type        = map(string)
  default     = {}
}
