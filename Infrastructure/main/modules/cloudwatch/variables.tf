variable "create_log_group" {
  description = "Whether to create a CloudWatch log group"
  type        = bool
  default     = true
}

variable "log_group_name" {
  description = "Name of the CloudWatch log group"
  type        = string
  default     = ""
}

variable "retention_in_days" {
  description = "Log retention in days"
  type        = number
  default     = 30
}

variable "kms_key_id" {
  description = "KMS key ARN used to encrypt the log group"
  type        = string
  default     = null
}

variable "create_alarm_topic" {
  description = "Create an SNS topic and notify it on every alarm in var.alarms"
  type        = bool
  default     = false
}

variable "alarm_topic_name" {
  description = "Name of the SNS topic created for alarm notifications"
  type        = string
  default     = "cloudwatch-alarms"
}

variable "alarms" {
  description = <<-EOT
    Map of CloudWatch metric alarms to create, keyed by alarm name. Each value supports:
    comparison_operator, evaluation_periods, metric_name, namespace, period, statistic,
    threshold, alarm_description, dimensions, treat_missing_data, alarm_actions, ok_actions.
  EOT
  type        = any
  default     = {}
}

variable "dashboard_name" {
  description = "Name of the CloudWatch dashboard"
  type        = string
  default     = ""
}

variable "dashboard_body" {
  description = "JSON body of the CloudWatch dashboard"
  type        = string
  default     = ""
}

variable "tags" {
  description = "Tags to apply to taggable resources"
  type        = map(string)
  default     = {}
}
