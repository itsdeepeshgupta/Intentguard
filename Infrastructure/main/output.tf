output "vpc_id" {
  value = module.vpc.vpc_id
}

output "app_server_public_ip" {
  description = "Address of the app (Elastic IP): http://<this ip>"
  value       = module.app_server.elastic_ip
}

output "app_server_instance_id" {
  value = module.app_server.instance_id
}

output "demo_server_instance_id" {
  value = module.ec2.instance_id
}

output "demo_server_public_ip" {
  value = module.ec2.public_ip
}

output "ecr_repository_urls" {
  description = "Push the frontend and backend images here"
  value       = { for k, m in module.ecr : k => m.repository_url }
}

output "secrets_manager_secret_arn" {
  value = module.secrets_manager.secret_arn
}

output "dynamodb_table_names" {
  value = [for m in module.dynamodb : m.table_name]
}

output "dynamodb_provisioned_table_names" {
  value = [for m in module.dynamodb_provisioned : m.table_name]
}

output "s3_bucket_name" {
  value = module.s3.bucket_name
}

output "security_group_ids" {
  value = { for k, m in module.security_groups : k => m.security_group_id }
}
