output "cluster_id" {
  description = "ID of the ECS cluster"
  value       = local.cluster_id
}

output "cluster_name" {
  description = "Name of the ECS cluster"
  value       = var.create_cluster ? module.ecs_cluster[0].cluster_name : var.cluster_name
}

output "cluster_arn" {
  description = "ARN of the ECS cluster"
  value       = var.create_cluster ? module.ecs_cluster[0].cluster_arn : null
}

output "log_group_name" {
  description = "Name of the CloudWatch log group the pipeline's task definition should write container logs to"
  value       = aws_cloudwatch_log_group.service_log_group.name
}

output "service_name" {
  description = "Name of the ECS service"
  value       = aws_ecs_service.service.name
}

output "service_id" {
  description = "ID of the ECS service"
  value       = aws_ecs_service.service.id
}

output "task_definition_family" {
  description = "Family name of the task definition - use this with a :revision suffix when registering new revisions in the pipeline"
  value       = aws_ecs_task_definition.task_definition.family
}

output "task_definition_arn" {
  description = "ARN of the bootstrap task definition created by Terraform"
  value       = aws_ecs_task_definition.task_definition.arn
}
