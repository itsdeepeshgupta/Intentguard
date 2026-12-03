resource "aws_lb" "load_balancer" {
  name                       = var.name
  load_balancer_type         = "application"
  internal                   = var.internal
  security_groups            = var.security_group_ids
  subnets                    = var.subnet_ids
  enable_deletion_protection = var.enable_deletion_protection

  tags = merge(var.tags, { Name = var.name })
}

resource "aws_lb_target_group" "target_group" {
  for_each    = var.target_groups
  name        = each.value.name
  port        = each.value.port
  protocol    = each.value.protocol
  target_type = "ip"
  vpc_id      = var.vpc_id

  health_check {
    path    = each.value.health_check_path
    matcher = each.value.health_check_matcher
  }

  tags = merge(var.tags, { Name = each.value.name })

  ### A changed port/protocol replaces the target group. The new one (new name) is created and
  ### the listener and rules are pointed at it before the old one is deleted, otherwise the
  ### delete fails with ResourceInUse. Give the target group a new name whenever its port changes.
  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_lb_listener" "listener" {
  load_balancer_arn = aws_lb.load_balancer.arn
  port              = var.listener_port
  protocol          = var.listener_protocol
  certificate_arn   = var.certificate_arn
  ssl_policy        = var.listener_protocol == "HTTPS" ? var.ssl_policy : null

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.target_group[var.default_target_group].arn
  }

  tags = var.tags
}

resource "aws_lb_listener_rule" "listener_rule" {
  for_each     = var.path_rules
  listener_arn = aws_lb_listener.listener.arn
  priority     = each.value.priority

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.target_group[each.value.target_group].arn
  }

  condition {
    path_pattern {
      values = each.value.paths
    }
  }

  tags = var.tags
}
