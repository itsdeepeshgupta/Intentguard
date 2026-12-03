##### VPC CONFIGURATION ######

module "vpc" {
  source                           = "./modules/vpc"
  create_vpc                       = var.create_vpc
  namevpc                          = var.namevpc
  vpc_cidr                         = var.vpc_cidr
  private1_subnet_cidr             = var.private1_subnet_cidr
  private2_subnet_cidr             = var.private2_subnet_cidr
  private3_subnet_cidr             = var.private3_subnet_cidr
  enable_nat_gateway               = var.enable_nat_gateway
  enable_vpn_gateway               = var.enable_vpn_gateway
  tgw_id                           = module.ram_accepter.resource_shared_id
  enable_dns_hostnames             = var.enable_dns_hostnames
  enable_dns_support               = var.enable_dns_support
  enable_dhcp_options              = var.enable_dhcp_options
  dhcp_options_domain_name         = var.dhcp_options_domain_name
  dhcp_options_domain_name_servers = var.dhcp_options_domain_name_servers
  alb_security_group_id            = aws_security_group.alb.id
  alb_target_ports                 = [for tg in var.alb_target_groups : tg.port]

}

module "ram_accepter" {
  source                       = "./modules/ram_accepter"
  ram_resource_share_arn_value = var.ram_resource_share_arn_value_main
}

module "tgw_attachment" {
  source                        = "./modules/tgw_attachment"
  for_each                      = module.vpc.vpc_definitions_value_main
  vpc_id_value                  = each.value.vpc_id
  subnet_ids_value              = each.value.subnets
  tgw_id_value                  = module.ram_accepter.resource_shared_id
  dns_support_value             = each.value.dns_support
  ipv6_support_value            = each.value.ipv6_support
  tgw_vpc_attachment_tags_value = each.value.tgw_vpc_attachment_tags

  all_tags_value = var.all_tags_value_main
}
#################################


##### AGENTIC RESOLVER CONFIGURATION ######

locals {
  workload_subnet_ids = [for i in var.workload_subnet_indexes : module.vpc.private_subnets[i]]
  alb_subnet_ids      = [for i in var.alb_subnet_indexes : module.vpc.private_subnets[i]]
}

module "ecr" {
  source               = "./modules/ecr"
  for_each             = var.ecr_repository_names
  repository_name      = each.value
  image_tag_mutability = var.ecr_image_tag_mutability
  force_delete         = var.ecr_force_delete
  encryption_type      = var.ecr_encryption_type
  kms_key_arn          = var.ecr_kms_key_arn
  repository_policy    = var.ecr_repository_policy
  tags                 = var.ecr_tags
}

module "secrets_manager" {
  source                  = "./modules/secrets_manager"
  secret_name             = var.secrets_manager_secret_name
  description             = var.secrets_manager_description
  kms_key_id              = var.secrets_manager_kms_key_id
  recovery_window_in_days = var.secrets_manager_recovery_window_in_days
  tags                    = var.secrets_manager_tags
}

module "cloudwatch" {
  source             = "./modules/cloudwatch"
  create_log_group   = var.cloudwatch_create_log_group
  log_group_name     = var.cloudwatch_log_group_name
  retention_in_days  = var.cloudwatch_retention_in_days
  kms_key_id         = var.cloudwatch_kms_key_id
  create_alarm_topic = var.cloudwatch_create_alarm_topic
  alarm_topic_name   = var.cloudwatch_alarm_topic_name
  alarms             = var.cloudwatch_alarms
  dashboard_name     = var.cloudwatch_dashboard_name
  dashboard_body     = var.cloudwatch_dashboard_body
  tags               = var.cloudwatch_tags
}

module "dynamodb" {
  source                         = "./modules/dynamodb"
  for_each                       = var.dynamodb_tables
  table_name                     = each.key
  billing_mode                   = var.dynamodb_billing_mode
  hash_key                       = each.value.hash_key
  hash_key_type                  = each.value.hash_key_type
  range_key                      = each.value.range_key
  range_key_type                 = each.value.range_key_type
  ttl_attribute                  = each.value.ttl_attribute
  point_in_time_recovery_enabled = var.dynamodb_point_in_time_recovery_enabled
  server_side_encryption_enabled = var.dynamodb_server_side_encryption_enabled
  kms_key_arn                    = var.dynamodb_kms_key_arn
  tags                           = var.dynamodb_tags
}

module "dynamodb_provisioned" {
  source                         = "./modules/dynamodb"
  for_each                       = var.dynamodb_provisioned_tables
  table_name                     = each.key
  billing_mode                   = var.dynamodb_provisioned_billing_mode
  read_capacity                  = each.value.read_capacity
  write_capacity                 = each.value.write_capacity
  hash_key                       = each.value.hash_key
  hash_key_type                  = each.value.hash_key_type
  range_key                      = each.value.range_key
  range_key_type                 = each.value.range_key_type
  ttl_attribute                  = each.value.ttl_attribute
  point_in_time_recovery_enabled = var.dynamodb_point_in_time_recovery_enabled
  server_side_encryption_enabled = var.dynamodb_server_side_encryption_enabled
  kms_key_arn                    = var.dynamodb_kms_key_arn
  tags                           = var.dynamodb_tags
}

module "s3" {
  source              = "./modules/s3"
  bucket_name         = var.s3_bucket_name
  force_destroy       = var.s3_force_destroy
  versioning_status   = var.s3_versioning_status
  block_public_access = var.s3_block_public_access
  tags                = var.s3_tags
}

### Used only by the EC2 instance: the same client default tags as the default provider
provider "aws" {
  alias  = "ec2_instance"
  region = var.region

  default_tags {
    tags = var.ec2_instance_default_tags
  }
}

module "ec2" {
  source = "./modules/ec2"
  providers = {
    aws          = aws
    aws.instance = aws.ec2_instance
  }
  create                            = var.ec2_create
  instance_name                     = var.ec2_instance_name
  instance_type                     = var.ec2_instance_type
  ami_id                            = var.ec2_ami_id
  ami_name_filter                   = var.ec2_ami_name_filter
  ami_owners                        = var.ec2_ami_owners
  vpc_id                            = module.vpc.vpc_id
  subnet_id                         = local.workload_subnet_ids[0]
  security_group_ids                = []
  security_group_name               = var.ec2_security_group_name
  ingress_rules                     = var.ec2_security_group_ingress
  associate_public_ip_address       = var.ec2_associate_public_ip_address
  metadata_http_endpoint            = var.ec2_metadata_http_endpoint
  metadata_http_tokens              = var.ec2_metadata_http_tokens
  key_pair_name                     = var.ec2_key_pair_name
  public_key                        = var.ec2_public_key
  root_volume_name                  = var.ec2_root_volume_name
  root_volume_size                  = var.ec2_root_volume_size
  root_volume_type                  = var.ec2_root_volume_type
  root_volume_encrypted             = var.ec2_root_volume_encrypted
  root_volume_delete_on_termination = var.ec2_root_volume_delete_on_termination
  tags                              = var.ec2_tags
}

### The ALB's own security group; the default security group lets it in on the target group ports
### Standalone security groups. An "open inbound port" request adds one line to security_group_ingress in the .tfvars.
module "security_groups" {
  source   = "./modules/security_group"
  for_each = var.security_groups

  name          = each.key
  description   = each.value.description
  vpc_id        = module.vpc.vpc_id
  ingress_rules = { for key, rule in var.security_group_ingress : key => rule if rule.security_group == each.key }
  tags          = var.security_group_tags
}

resource "aws_security_group" "alb" {
  name        = var.alb_security_group_name
  description = "Internal ALB ${var.alb_name}"
  vpc_id      = module.vpc.vpc_id

  dynamic "ingress" {
    for_each = var.alb_security_group_ingress
    content {
      description = ingress.key
      from_port   = ingress.value.port
      to_port     = ingress.value.port
      protocol    = ingress.value.protocol
      cidr_blocks = ingress.value.cidr_blocks
    }
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.alb_tags, { Name = var.alb_security_group_name })
}

module "alb" {
  source                     = "./modules/alb"
  depends_on                 = [module.vpc]
  name                       = var.alb_name
  internal                   = var.alb_internal
  vpc_id                     = module.vpc.vpc_id
  subnet_ids                 = local.alb_subnet_ids
  security_group_ids         = [aws_security_group.alb.id]
  listener_port              = var.alb_listener_port
  listener_protocol          = var.alb_listener_protocol
  certificate_arn            = var.alb_certificate_arn
  ssl_policy                 = var.alb_ssl_policy
  enable_deletion_protection = var.alb_enable_deletion_protection
  target_groups              = var.alb_target_groups
  default_target_group       = var.alb_default_target_group
  path_rules                 = var.alb_path_rules
  tags                       = var.alb_tags
}

data "aws_iam_policy_document" "ecs_tasks_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "execution" {
  name               = var.iam_execution_role_name
  assume_role_policy = data.aws_iam_policy_document.ecs_tasks_assume_role.json

  tags = var.iam_tags
}

resource "aws_iam_role_policy_attachment" "execution" {
  role       = aws_iam_role.execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

resource "aws_iam_role" "task" {
  name               = var.iam_task_role_name
  assume_role_policy = data.aws_iam_policy_document.ecs_tasks_assume_role.json

  tags = var.iam_tags
}

resource "aws_iam_role_policy" "task" {
  name = var.iam_task_role_policy_name
  role = aws_iam_role.task.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "S3InvestigationAndRemediation"
        Effect = "Allow"
        Action = [
          "s3:GetBucketAcl",
          "s3:GetBucketPolicy",
          "s3:GetBucketPolicyStatus",
          "s3:GetBucketLocation",
          "s3:GetBucketTagging",
          "s3:GetBucketPublicAccessBlock",
          "s3:ListBucket",
          "s3:PutBucketPolicy",
        ]
        Resource = "*"
      },
      {
        Sid    = "EC2InvestigationAndRemediation"
        Effect = "Allow"
        Action = [
          "ec2:DescribeInstances",
          "ec2:DescribeInstanceStatus",
          "ec2:DescribeTags",
          "ec2:DescribeInstanceAttribute",
          "ec2:DescribeVolumes",
          "ec2:DescribeSecurityGroups",
          "ec2:DescribeNetworkInterfaces",
          "ec2:RebootInstances",
        ]
        Resource = "*"
      },
      {
        Sid    = "DynamoDBInvestigationAndRemediation"
        Effect = "Allow"
        Action = [
          "dynamodb:DescribeTable",
          "dynamodb:ListTagsOfResource",
          "dynamodb:UpdateTable",
        ]
        Resource = "*"
      },
      {
        Sid    = "CloudWatchInvestigation"
        Effect = "Allow"
        Action = [
          "cloudwatch:GetMetricData",
          "cloudwatch:GetMetricStatistics",
          "cloudwatch:ListMetrics",
          "cloudwatch:DescribeAlarms",
        ]
        Resource = "*"
      },
      {
        Sid    = "CloudWatchLogsInvestigation"
        Effect = "Allow"
        Action = [
          "logs:DescribeLogGroups",
          "logs:DescribeLogStreams",
          "logs:GetLogEvents",
          "logs:FilterLogEvents",
        ]
        Resource = "*"
      },
      {
        Sid    = "CloudTrailInvestigation"
        Effect = "Allow"
        Action = [
          "cloudtrail:LookupEvents",
          "cloudtrail:GetTrailStatus",
          "cloudtrail:DescribeTrails",
        ]
        Resource = "*"
      },
      {
        Sid    = "ECSInvestigation"
        Effect = "Allow"
        Action = [
          "ecs:DescribeClusters",
          "ecs:DescribeServices",
          "ecs:DescribeTasks",
          "ecs:DescribeTaskDefinition",
          "ecs:ListTasks",
        ]
        Resource = "*"
      },
      {
        Sid    = "ELBInvestigation"
        Effect = "Allow"
        Action = [
          "elasticloadbalancing:DescribeTargetGroups",
        ]
        Resource = "*"
      },
      {
        Sid    = "BedrockInvoke"
        Effect = "Allow"
        Action = [
          "bedrock:InvokeModel",
          "bedrock:InvokeModelWithResponseStream",
        ]
        Resource = [
          "arn:aws:bedrock:*:${data.aws_caller_identity.current.account_id}:inference-profile/*",
          "arn:aws:bedrock:*::foundation-model/anthropic.*",
        ]
      },
      {
        Sid    = "SSMInvestigation"
        Effect = "Allow"
        Action = [
          "ssm:DescribeInstanceInformation",
        ]
        Resource = "*"
      },
      {
        Sid    = "ApplicationTagLookup"
        Effect = "Allow"
        Action = [
          "tag:GetTagValues",
          "tag:GetResources",
        ]
        Resource = "*"
      },
      {
        ### The backend's own data: users, tokens, tickets, agent responses, checkpoints ###
        Sid    = "BackendDynamoDBData"
        Effect = "Allow"
        Action = [
          "dynamodb:GetItem",
          "dynamodb:PutItem",
          "dynamodb:UpdateItem",
          "dynamodb:DeleteItem",
          "dynamodb:Query",
          "dynamodb:Scan",
          "dynamodb:BatchGetItem",
          "dynamodb:BatchWriteItem",
        ]
        Resource = flatten([
          for m in module.dynamodb : [m.table_arn, "${m.table_arn}/index/*"]
        ])
      },
    ]
  })
}

### Lets ECS (execution role) read the secret it injects into the backend container ###
resource "aws_iam_role_policy" "execution_secrets" {
  name = "${var.iam_execution_role_name}-secrets"
  role = aws_iam_role.execution.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "ReadBackendSecret"
        Effect   = "Allow"
        Action   = ["secretsmanager:GetSecretValue"]
        Resource = [module.secrets_manager.secret_arn]
      },
    ]
  })
}

module "ecs_frontend" {
  source                    = "./modules/ecs_fargate"
  depends_on                = [module.alb, aws_iam_role_policy_attachment.execution]
  region                    = var.region
  create_cluster            = true
  cluster_name              = var.ecs_cluster_name
  enable_container_insights = var.ecs_enable_container_insights
  fargate_base              = var.ecs_fargate_base
  fargate_weight            = var.ecs_fargate_weight
  fargate_spot_weight       = var.ecs_fargate_spot_weight
  service_name              = var.ecs_frontend.service_name
  task_definition_family    = var.ecs_frontend.task_family
  container_name            = var.ecs_frontend.container_name
  container_image           = "${module.ecr["frontend"].repository_url}:${var.ecs_frontend.image_tag}"
  container_port            = var.ecs_frontend.container_port
  cpu                       = var.ecs_frontend.cpu
  memory                    = var.ecs_frontend.memory
  desired_count             = var.ecs_frontend.desired_count
  subnet_ids                = local.workload_subnet_ids
  assign_public_ip          = var.ecs_assign_public_ip
  security_group_ids        = [module.vpc.default_security_group]
  enable_load_balancer      = true
  target_group_arn          = module.alb.target_group_arns["frontend"]
  log_retention_in_days     = var.ecs_log_retention_in_days
  container_environment = concat(
    var.ecs_frontend.container_environment,
    [{ name = "BACKEND_URL", value = "${lower(var.alb_listener_protocol)}://${module.alb.dns_name}:${var.alb_listener_port}" }]
  )
  container_secrets                 = var.ecs_frontend.container_secrets
  enable_execute_command            = var.ecs_enable_execute_command
  health_check_grace_period_seconds = var.ecs_frontend.health_check_grace
  enable_deployment_circuit_breaker = var.ecs_enable_deployment_circuit_breaker
  execution_role_arn                = aws_iam_role.execution.arn
  enable_log_configuration          = true
  tags                              = var.ecs_tags
}

module "ecs_backend" {
  source                 = "./modules/ecs_fargate"
  depends_on             = [module.alb, aws_iam_role_policy_attachment.execution, aws_iam_role_policy.execution_secrets]
  region                 = var.region
  create_cluster         = false
  cluster_name           = var.ecs_cluster_name
  existing_cluster_id    = module.ecs_frontend.cluster_id
  service_name           = var.ecs_backend.service_name
  task_definition_family = var.ecs_backend.task_family
  container_name         = var.ecs_backend.container_name
  container_image        = "${module.ecr["backend"].repository_url}:${var.ecs_backend.image_tag}"
  container_port         = var.ecs_backend.container_port
  cpu                    = var.ecs_backend.cpu
  memory                 = var.ecs_backend.memory
  desired_count          = var.ecs_backend.desired_count
  subnet_ids             = local.workload_subnet_ids
  assign_public_ip       = var.ecs_assign_public_ip
  security_group_ids     = [module.vpc.default_security_group]
  enable_load_balancer   = true
  target_group_arn       = module.alb.target_group_arns["backend"]
  log_retention_in_days  = var.ecs_log_retention_in_days
  container_environment  = var.ecs_backend.container_environment
  container_secrets = concat(
    var.ecs_backend.container_secrets,
    ### One JSON key of the Secrets Manager secret per variable: "<secret arn>:<KEY>::" ###
    [for k in var.backend_secret_keys : { name = k, valueFrom = "${module.secrets_manager.secret_arn}:${k}::" }]
  )
  enable_execute_command            = var.ecs_enable_execute_command
  health_check_grace_period_seconds = var.ecs_backend.health_check_grace
  enable_deployment_circuit_breaker = var.ecs_enable_deployment_circuit_breaker
  execution_role_arn                = aws_iam_role.execution.arn
  task_role_arn                     = aws_iam_role.task.arn
  enable_log_configuration          = true
  tags                              = var.ecs_tags
}

module "vpc_endpoints" {
  source                  = "./modules/vpc_endpoints"
  region                  = var.region
  name                    = var.vpc_endpoints_name
  vpc_id                  = module.vpc.vpc_id
  subnet_ids              = local.workload_subnet_ids
  route_table_ids         = var.vpc_endpoints_route_table_ids
  interface_services      = var.vpc_endpoints_interface_services
  gateway_services        = var.vpc_endpoints_gateway_services
  private_dns_enabled     = var.vpc_endpoints_private_dns_enabled
  security_group_ids      = [module.vpc.default_security_group]
  interface_endpoint_type = var.vpc_endpoints_interface_endpoint_type
  gateway_endpoint_type   = var.vpc_endpoints_gateway_endpoint_type
  tags                    = var.vpc_endpoints_tags
}
#################################
