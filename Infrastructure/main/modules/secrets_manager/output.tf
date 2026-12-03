output "secret_arn" {
  description = "ARN of the secret"
  value       = aws_secretsmanager_secret.secret.arn
}

output "secret_id" {
  description = "ID of the secret"
  value       = aws_secretsmanager_secret.secret.id
}

output "secret_name" {
  description = "Name of the secret"
  value       = aws_secretsmanager_secret.secret.name
}
