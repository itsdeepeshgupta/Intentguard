output "alb_arn" {
  value = aws_lb.load_balancer.arn
}

output "dns_name" {
  value = aws_lb.load_balancer.dns_name
}

output "target_group_arns" {
  value = { for k, v in aws_lb_target_group.target_group : k => v.arn }
}
