##### NETWORK: one VPC with one public subnet, an internet gateway and a route to it ######
# No Transit Gateway, no load balancer, no NAT: the servers get public addresses and are protected by security groups.

module "vpc" {
  source                  = "./modules/vpc"
  name                    = var.vpc_name
  cidr                    = var.vpc_cidr
  public_subnet_name      = var.public_subnet_name
  public_subnet_cidr      = var.public_subnet_cidr
  internet_gateway_name   = var.internet_gateway_name
  public_route_table_name = var.public_route_table_name
  enable_dns_hostnames    = true
  enable_dns_support      = true
}

##### IMAGES, SECRETS AND DATA ######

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

##### SECURITY GROUPS (standalone) #####
# One entry per group in security_groups. An "open inbound port" request adds ONE line to security_group_ingress
# in the .tfvars file; the agent opens a pull request with exactly that line.

module "security_groups" {
  source   = "./modules/security_group"
  for_each = var.security_groups

  name          = each.key
  description   = each.value.description
  vpc_id        = module.vpc.vpc_id
  ingress_rules = { for key, rule in var.security_group_ingress : key => rule if rule.security_group == each.key }
  tags          = var.security_group_tags
}

##### IAM USERS (UC-06) #####
# An "IAM User Onboarding" request adds ONE line to iam_users in the .tfvars file: the user and its one group.
# Groups (and the managed policies they carry) are only ever defined by people, in iam_groups.

module "iam_users" {
  source = "./modules/iam_users"
  groups = var.iam_groups
  users  = var.iam_users
}

##### SSH KEY PAIR (one key, used by both servers) #####

resource "aws_key_pair" "main" {
  key_name   = var.ssh_key_pair_name
  public_key = var.ssh_public_key

  tags = { Name = var.ssh_key_pair_name }
}

##### IDENTITY OF THE APP SERVER #####

data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "app" {
  name               = var.app_iam_role_name
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json
}

resource "aws_iam_role_policy" "app" {
  name = var.app_iam_policy_name
  role = aws_iam_role.app.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "EcrLogin"
        Effect   = "Allow"
        Action   = ["ecr:GetAuthorizationToken"]
        Resource = "*"
      },
      {
        Sid    = "EcrPull"
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchGetImage",
        ]
        Resource = [for m in module.ecr : m.repository_arn]
      },
      {
        Sid      = "ReadAppSecret"
        Effect   = "Allow"
        Action   = ["secretsmanager:GetSecretValue"]
        Resource = [module.secrets_manager.secret_arn]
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
        Sid    = "IAMUserInvestigation"
        Effect = "Allow"
        Action = [
          "iam:GetUser",
          "iam:ListGroupsForUser",
          "iam:GetGroup",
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
        Sid      = "SSMInvestigation"
        Effect   = "Allow"
        Action   = ["ssm:DescribeInstanceInformation"]
        Resource = "*"
      },
      {
        Sid      = "ApplicationTagLookup"
        Effect   = "Allow"
        Action   = ["tag:GetTagValues", "tag:GetResources"]
        Resource = "*"
      },
    ]
  })
}

resource "aws_iam_instance_profile" "app" {
  name = var.app_iam_instance_profile_name
  role = aws_iam_role.app.name
}

##### APP SERVER: runs the frontend and backend containers #####

locals {
  # Starts the containers at boot (and again whenever /opt/intentguard/deploy.sh is run)
  app_user_data = templatefile("${path.module}/templates/app_user_data.sh.tftpl", {
    region              = var.region
    secret_name         = var.secrets_manager_secret_name
    ecr_registry        = split("/", module.ecr["backend"].repository_url)[0]
    backend_image       = "${module.ecr["backend"].repository_url}:${var.app_backend_image_tag}"
    frontend_image      = "${module.ecr["frontend"].repository_url}:${var.app_frontend_image_tag}"
    backend_port        = var.app_backend_port
    frontend_port       = var.app_frontend_port
    backend_environment = var.app_backend_environment
  })
}

module "app_server" {
  source = "./modules/ec2"
  providers = {
    aws          = aws
    aws.instance = aws.ec2_instance
  }
  create                            = true
  instance_name                     = var.app_instance_name
  instance_type                     = var.app_instance_type
  ami_id                            = var.ec2_ami_id
  ami_name_filter                   = var.ec2_ami_name_filter
  ami_owners                        = var.ec2_ami_owners
  vpc_id                            = module.vpc.vpc_id
  subnet_id                         = module.vpc.public_subnet_id
  security_group_ids                = [module.security_groups[var.app_security_group_name].security_group_id]
  security_group_name               = var.app_instance_security_group_name
  ingress_rules                     = {}
  associate_public_ip_address       = true
  metadata_http_endpoint            = var.ec2_metadata_http_endpoint
  metadata_http_tokens              = var.ec2_metadata_http_tokens
  existing_key_pair_name            = aws_key_pair.main.key_name
  root_volume_name                  = var.app_root_volume_name
  root_volume_size                  = var.app_root_volume_size
  root_volume_type                  = var.app_root_volume_type
  root_volume_encrypted             = true
  root_volume_delete_on_termination = true
  iam_instance_profile              = aws_iam_instance_profile.app.name
  user_data                         = local.app_user_data
  allocate_elastic_ip               = true
  tags                              = {}
}

##### DEMO SERVER: the target for the security group demo #####
# The agent edits the ec2_* lines (resize) and the security_group_ingress lines (open a port) of the .tfvars file.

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
  subnet_id                         = module.vpc.public_subnet_id
  security_group_ids                = [module.security_groups[var.demo_security_group_name].security_group_id]
  security_group_name               = var.ec2_security_group_name
  ingress_rules                     = var.ec2_security_group_ingress
  associate_public_ip_address       = var.ec2_associate_public_ip_address
  metadata_http_endpoint            = var.ec2_metadata_http_endpoint
  metadata_http_tokens              = var.ec2_metadata_http_tokens
  existing_key_pair_name            = aws_key_pair.main.key_name
  root_volume_name                  = var.ec2_root_volume_name
  root_volume_size                  = var.ec2_root_volume_size
  root_volume_type                  = var.ec2_root_volume_type
  root_volume_encrypted             = var.ec2_root_volume_encrypted
  root_volume_delete_on_termination = var.ec2_root_volume_delete_on_termination
  tags                              = var.ec2_tags
}
