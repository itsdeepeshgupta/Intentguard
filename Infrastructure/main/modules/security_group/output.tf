output "security_group_id" {
  value = aws_security_group.this.id
}

output "security_group_arn" {
  value = aws_security_group.this.arn
}

output "ingress_rule_ids" {
  value = { for key, rule in aws_vpc_security_group_ingress_rule.ingress : key => rule.id }
}
