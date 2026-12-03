######  ACCOUNT AWS_ROLE ####
variable "AWS_ROLE" {}
variable "ENVIRONMENT" {}

######  VPC CONFIGURATION ####3
variable "create_vpc" {
  default = "true"
}


variable "namevpc" {
  default = "default"
}
variable "vpc_cidr" {

}

variable "private1_subnet_cidr" {

}
variable "private2_subnet_cidr" {

}
variable "private3_subnet_cidr" {

}

variable "enable_nat_gateway" {
  type    = bool
  default = "false"
}
variable "enable_vpn_gateway" {
  type    = bool
  default = "false"
}

variable "enable_dns_hostnames" { type = bool }
variable "enable_dns_support" { type = bool }
variable "enable_dhcp_options" { type = bool }
variable "dhcp_options_domain_name" {}
variable "dhcp_options_domain_name_servers" { type = list(string) }

// #### VPC & TGW #################
variable "all_tags_value_main" {}
variable "ram_resource_share_arn_value_main" {}

######  AGENTIC RESOLVER ####
variable "region" { type = string }
variable "workload_subnet_indexes" {
  description = "Indexes into module.vpc private_subnets for ECS tasks and interface endpoints (the /27)"
  type        = list(number)
}
variable "alb_subnet_indexes" {
  description = "Indexes into module.vpc private_subnets for the internal ALB (must include the AZ of the ECS tasks)"
  type        = list(number)
}

######  ECR CONFIGURATION ####
variable "ecr_repository_names" {
  description = "Repository names keyed by app: frontend, backend"
  type        = map(string)
}
variable "ecr_image_tag_mutability" { type = string }
variable "ecr_force_delete" { type = bool }
variable "ecr_encryption_type" { type = string }
variable "ecr_kms_key_arn" { type = string }
variable "ecr_repository_policy" { type = string }
variable "ecr_tags" { type = map(string) }

######  SECRETS MANAGER CONFIGURATION ####
variable "secrets_manager_secret_name" { type = string }
variable "secrets_manager_description" { type = string }
variable "secrets_manager_kms_key_id" { type = string }
variable "secrets_manager_recovery_window_in_days" { type = number }
variable "secrets_manager_tags" { type = map(string) }

######  CLOUDWATCH CONFIGURATION ####
variable "cloudwatch_create_log_group" { type = bool }
variable "cloudwatch_log_group_name" { type = string }
variable "cloudwatch_retention_in_days" { type = number }
variable "cloudwatch_kms_key_id" { type = string }
variable "cloudwatch_create_alarm_topic" { type = bool }
variable "cloudwatch_alarm_topic_name" { type = string }
variable "cloudwatch_alarms" { type = any }
variable "cloudwatch_dashboard_name" { type = string }
variable "cloudwatch_dashboard_body" { type = string }
variable "cloudwatch_tags" { type = map(string) }

######  DYNAMODB CONFIGURATION ####
variable "dynamodb_tables" {
  type = map(object({
    hash_key       = string
    hash_key_type  = string
    range_key      = string
    range_key_type = string
    ttl_attribute  = string
  }))
}
variable "dynamodb_provisioned_tables" {
  description = "Provisioned-capacity tables keyed by exact table name"
  type = map(object({
    hash_key       = string
    hash_key_type  = string
    range_key      = string
    range_key_type = string
    ttl_attribute  = string
    read_capacity  = number
    write_capacity = number
  }))
}
variable "dynamodb_provisioned_billing_mode" { type = string }
variable "dynamodb_billing_mode" { type = string }
variable "dynamodb_point_in_time_recovery_enabled" { type = bool }
variable "dynamodb_server_side_encryption_enabled" { type = bool }
variable "dynamodb_kms_key_arn" { type = string }
variable "dynamodb_tags" { type = map(string) }

######  S3 CONFIGURATION ####
variable "s3_bucket_name" { type = string }
variable "s3_force_destroy" { type = bool }
variable "s3_versioning_status" { type = string }
variable "s3_block_public_access" {
  description = "true = block all public access to the S3 bucket, false = allow it"
  type        = bool
  default     = true
}
variable "s3_tags" { type = map(string) }

######  EC2 CONFIGURATION ####
variable "ec2_instance_name" { type = string }
variable "ec2_create" {
  description = "false skips the EC2 instance (e.g. while an SCP blocks ec2:RunInstances)"
  type        = bool
  default     = true
}
variable "ec2_instance_type" { type = string }
variable "ec2_ami_id" {
  type    = string
  default = null
}
variable "ec2_ami_name_filter" {
  type    = string
  default = null
}
variable "ec2_ami_owners" {
  type    = list(string)
  default = []
}
variable "ec2_associate_public_ip_address" { type = bool }
variable "ec2_metadata_http_endpoint" { type = string }
variable "ec2_metadata_http_tokens" { type = string }
variable "ec2_key_pair_name" { type = string }
variable "ec2_public_key" {
  description = "OpenSSH public key for the EC2 key pair; null = no key pair"
  type        = string
  validation {
    condition     = var.ec2_public_key == null || can(regex("^(ssh-ed25519|ssh-rsa|ecdsa-sha2-nistp256|ecdsa-sha2-nistp384|ecdsa-sha2-nistp521) [A-Za-z0-9+/=]+", var.ec2_public_key))
    error_message = "The ec2_public_key value must be null or an OpenSSH public key (it starts with ssh-ed25519 or ssh-rsa)."
  }
}
variable "ec2_security_group_name" { type = string }
variable "ec2_security_group_ingress" {
  description = "Inbound rules of the EC2 security group, keyed by rule description"
  type = map(object({
    port        = number
    protocol    = string
    cidr_blocks = list(string)
  }))
}
variable "security_groups" {
  description = "Standalone security groups managed by the security_group module, keyed by name"
  type = map(object({
    description = string
  }))
  default = {}
}
variable "security_group_ingress" {
  description = "Inbound rules of those groups, one entry per rule (the agent adds a rule as one line here)"
  type = map(object({
    security_group = string
    port           = number
    protocol       = string
    cidr           = string
  }))
  default = {}
}
variable "security_group_tags" {
  type    = map(string)
  default = {}
}
variable "ec2_root_volume_name" { type = string }
variable "ec2_root_volume_size" { type = number }
variable "ec2_root_volume_type" { type = string }
variable "ec2_root_volume_encrypted" { type = bool }
variable "ec2_root_volume_delete_on_termination" { type = bool }
variable "ec2_tags" { type = map(string) }
variable "ec2_instance_default_tags" {
  description = "Default tags for the EC2 instance only (the same client default tags as the default provider)"
  type        = map(string)
}

######  IAM CONFIGURATION ####
variable "iam_execution_role_name" { type = string }
variable "iam_task_role_name" { type = string }
variable "iam_task_role_policy_name" { type = string }
variable "iam_tags" { type = map(string) }

######  ECS FARGATE CONFIGURATION (shared) ####
variable "ecs_cluster_name" { type = string }
variable "ecs_enable_container_insights" { type = bool }
variable "ecs_fargate_base" { type = number }
variable "ecs_fargate_weight" { type = number }
variable "ecs_fargate_spot_weight" { type = number }
variable "ecs_assign_public_ip" { type = bool }
variable "ecs_log_retention_in_days" { type = number }
variable "ecs_enable_execute_command" { type = bool }
variable "ecs_enable_deployment_circuit_breaker" { type = bool }
variable "ecs_tags" { type = map(string) }

######  ECS SERVICES (per service) ####
variable "ecs_frontend" {
  type = object({
    service_name       = string
    task_family        = string
    container_name     = string
    image_tag          = string
    container_port     = number
    cpu                = number
    memory             = number
    desired_count      = number
    health_check_grace = number
    container_environment = list(object({
      name  = string
      value = string
    }))
    container_secrets = list(object({
      name      = string
      valueFrom = string
    }))
  })
}
variable "ecs_backend" {
  type = object({
    service_name       = string
    task_family        = string
    container_name     = string
    image_tag          = string
    container_port     = number
    cpu                = number
    memory             = number
    desired_count      = number
    health_check_grace = number
    container_environment = list(object({
      name  = string
      value = string
    }))
    container_secrets = list(object({
      name      = string
      valueFrom = string
    }))
  })
}

variable "backend_secret_keys" {
  description = "JSON keys of the Secrets Manager secret injected into the backend container as environment variables"
  type        = list(string)
  default     = []
}

######  ALB CONFIGURATION ####
variable "alb_name" { type = string }
variable "alb_internal" { type = bool }
variable "alb_listener_port" { type = number }
variable "alb_listener_protocol" { type = string }
variable "alb_certificate_arn" { type = string }
variable "alb_ssl_policy" {
  type    = string
  default = "ELBSecurityPolicy-TLS13-1-2-2021-06"
}
variable "alb_enable_deletion_protection" { type = bool }
variable "alb_target_groups" {
  type = map(object({
    name                 = string
    port                 = number
    protocol             = string
    health_check_path    = string
    health_check_matcher = string
  }))
}
variable "alb_default_target_group" { type = string }
variable "alb_path_rules" {
  type = map(object({
    priority     = number
    target_group = string
    paths        = list(string)
  }))
}
variable "alb_tags" { type = map(string) }
variable "alb_security_group_name" { type = string }
variable "alb_security_group_ingress" {
  description = "Inbound rules of the ALB security group, keyed by rule description"
  type = map(object({
    port        = number
    protocol    = string
    cidr_blocks = list(string)
  }))
}

######  VPC ENDPOINTS CONFIGURATION ####
variable "vpc_endpoints_name" { type = string }
variable "vpc_endpoints_interface_services" { type = list(string) }
variable "vpc_endpoints_private_dns_enabled" { type = bool }
variable "vpc_endpoints_tags" { type = map(string) }
variable "vpc_endpoints_interface_endpoint_type" { type = string }
variable "vpc_endpoints_gateway_services" { type = list(string) }
variable "vpc_endpoints_route_table_ids" { type = list(string) }
variable "vpc_endpoints_gateway_endpoint_type" { type = string }
