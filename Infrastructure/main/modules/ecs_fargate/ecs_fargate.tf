module "ecs_cluster" {
  count   = var.create_cluster ? 1 : 0
  source  = "terraform-aws-modules/ecs/aws"
  version = "4.1.3"

  cluster_name = var.cluster_name

  cluster_settings = {
    name  = "containerInsights"
    value = var.enable_container_insights ? "enabled" : "disabled"
  }

  fargate_capacity_providers = {
    FARGATE = {
      default_capacity_provider_strategy = {
        base   = var.fargate_base
        weight = var.fargate_weight
      }
    }
    FARGATE_SPOT = {
      default_capacity_provider_strategy = {
        weight = var.fargate_spot_weight
      }
    }
  }

  tags = var.tags
}

locals {
  cluster_id = var.create_cluster ? module.ecs_cluster[0].cluster_id : var.existing_cluster_id
}

resource "aws_cloudwatch_log_group" "service_log_group" {
  name              = "/ecs/${var.service_name}"
  retention_in_days = var.log_retention_in_days

  tags = var.tags
}

locals {
  container_name = var.container_name != "" ? var.container_name : var.service_name
  host_port      = var.host_port != null ? var.host_port : var.container_port
}

resource "aws_ecs_task_definition" "task_definition" {
  family                   = var.task_definition_family != null ? var.task_definition_family : var.service_name
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = var.cpu
  memory                   = var.memory
  execution_role_arn       = var.execution_role_arn
  task_role_arn            = var.task_role_arn

  ### awslogs requires execution_role_arn ###
  container_definitions = jsonencode([
    merge(
      {
        name      = local.container_name
        image     = var.container_image
        essential = true
        portMappings = [
          {
            containerPort = var.container_port
            hostPort      = local.host_port
            protocol      = "tcp"
          }
        ]
        environment = var.container_environment
        secrets     = var.container_secrets
      },
      var.enable_log_configuration ? {
        logConfiguration = {
          logDriver = "awslogs"
          options = {
            "awslogs-group"         = aws_cloudwatch_log_group.service_log_group.name
            "awslogs-region"        = var.region
            "awslogs-stream-prefix" = "ecs"
          }
        }
      } : {}
    )
  ])

  tags = var.tags
}

resource "aws_ecs_service" "service" {
  name                              = var.service_name
  cluster                           = local.cluster_id
  task_definition                   = aws_ecs_task_definition.task_definition.arn
  desired_count                     = var.desired_count
  launch_type                       = "FARGATE"
  enable_execute_command            = var.enable_execute_command
  health_check_grace_period_seconds = var.health_check_grace_period_seconds

  network_configuration {
    subnets          = var.subnet_ids
    security_groups  = var.security_group_ids
    assign_public_ip = var.assign_public_ip
  }

  dynamic "load_balancer" {
    for_each = var.enable_load_balancer ? [1] : []
    content {
      target_group_arn = var.target_group_arn
      container_name   = local.container_name
      container_port   = var.container_port
    }
  }

  dynamic "deployment_circuit_breaker" {
    for_each = var.enable_deployment_circuit_breaker ? [1] : []
    content {
      enable   = true
      rollback = true
    }
  }

  tags = var.tags

  ### task_definition is NOT ignored: a changed container port must reach the service in the same
  ### apply, otherwise UpdateService fails (the old revision lacks the new port). The pipeline only
  ### swaps the image tag, so the next terraform apply resets the service to the revision Terraform
  ### registered (same :latest image).
  lifecycle {
    ignore_changes = [desired_count]
  }
}
