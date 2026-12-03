output "log_group_name" {
  description = "Name of the created log group"
  value       = var.create_log_group ? aws_cloudwatch_log_group.log_group[0].name : null
}

output "log_group_arn" {
  description = "ARN of the created log group"
  value       = var.create_log_group ? aws_cloudwatch_log_group.log_group[0].arn : null
}

output "alarm_topic_arn" {
  description = "ARN of the SNS topic used for alarm notifications"
  value       = var.create_alarm_topic ? aws_sns_topic.alarms[0].arn : null
}

output "alarm_arns" {
  description = "Map of created alarm names to their ARNs"
  value       = { for name, alarm in aws_cloudwatch_metric_alarm.metric_alarm : name => alarm.arn }
}
