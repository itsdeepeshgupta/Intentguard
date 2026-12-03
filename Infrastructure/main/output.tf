output "ram_source_shared_id" {
  description = "RAM SHARED - RESOURCES ID"
  value       = module.ram_accepter.resource_shared_id
}

output "alb_dns_name" {
  description = "Internal ALB DNS name (single entry point for the application)"
  value       = module.alb.dns_name
}

output "ecr_repository_urls" {
  description = "ECR repository URLs (frontend, backend)"
  value       = { for k, m in module.ecr : k => m.repository_url }
}

output "secrets_manager_secret_arn" {
  value = module.secrets_manager.secret_arn
}

output "cloudwatch_log_group_name" {
  value = module.cloudwatch.log_group_name
}

output "dynamodb_table_names" {
  description = "Names of the DynamoDB tables"
  value       = [for m in module.dynamodb : m.table_name]
}

output "ecs_cluster_name" {
  value = module.ecs_frontend.cluster_name
}

output "ecs_service_names" {
  value = {
    frontend = module.ecs_frontend.service_name
    backend  = module.ecs_backend.service_name
  }
}

output "ecs_task_definition_families" {
  value = {
    frontend = module.ecs_frontend.task_definition_family
    backend  = module.ecs_backend.task_definition_family
  }
}

output "ecs_execution_role_arn" {
  value = aws_iam_role.execution.arn
}

output "ecs_task_role_arn" {
  description = "Backend task role"
  value       = aws_iam_role.task.arn
}

output "s3_bucket_name" {
  value = module.s3.bucket_name
}

output "s3_bucket_arn" {
  value = module.s3.bucket_arn
}

output "dynamodb_provisioned_table_names" {
  value = [for m in module.dynamodb_provisioned : m.table_name]
}

output "ec2_instance_id" {
  value = module.ec2.instance_id
}

output "ec2_private_ip" {
  value = module.ec2.private_ip
}

output "alb_security_group_id" {
  value = aws_security_group.alb.id
}

output "ec2_security_group_id" {
  value = module.ec2.security_group_id
}
