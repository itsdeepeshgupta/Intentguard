resource "aws_secretsmanager_secret" "secret" {
  name                    = var.secret_name
  description             = var.description
  kms_key_id              = var.kms_key_id
  recovery_window_in_days = var.recovery_window_in_days

  tags = var.tags
}

resource "aws_secretsmanager_secret_version" "secret_version" {
  count     = var.secret_string != null || var.secret_key_value != null ? 1 : 0
  secret_id = aws_secretsmanager_secret.secret.id

  secret_string = var.secret_key_value != null ? jsonencode(var.secret_key_value) : var.secret_string
}
