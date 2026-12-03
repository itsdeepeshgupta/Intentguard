resource "aws_cloudwatch_log_group" "log_group" {
  count             = var.create_log_group ? 1 : 0
  name              = var.log_group_name
  retention_in_days = var.retention_in_days
  kms_key_id        = var.kms_key_id

  tags = var.tags
}

resource "aws_sns_topic" "alarms" {
  count = var.create_alarm_topic ? 1 : 0
  name  = var.alarm_topic_name

  tags = var.tags
}

resource "aws_cloudwatch_metric_alarm" "metric_alarm" {
  for_each = var.alarms

  alarm_name          = each.key
  comparison_operator = each.value.comparison_operator
  evaluation_periods  = each.value.evaluation_periods
  metric_name         = each.value.metric_name
  namespace           = each.value.namespace
  period              = each.value.period
  statistic           = each.value.statistic
  threshold           = each.value.threshold
  alarm_description   = try(each.value.alarm_description, null)
  dimensions          = try(each.value.dimensions, {})
  treat_missing_data  = try(each.value.treat_missing_data, "missing")

  alarm_actions = var.create_alarm_topic ? [aws_sns_topic.alarms[0].arn] : try(each.value.alarm_actions, [])
  ok_actions    = var.create_alarm_topic ? [aws_sns_topic.alarms[0].arn] : try(each.value.ok_actions, [])

  tags = var.tags
}

resource "aws_cloudwatch_dashboard" "dashboard" {
  count          = var.dashboard_body != "" ? 1 : 0
  dashboard_name = var.dashboard_name
  dashboard_body = var.dashboard_body
}
