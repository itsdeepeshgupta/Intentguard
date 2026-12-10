variable "region" { type = string }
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

### Network
variable "default_tags" {
  description = "Tags put on every resource"
  type        = map(string)
}
variable "vpc_name" { type = string }
variable "vpc_cidr" { type = string }
variable "public_subnet_name" { type = string }
variable "public_subnet_cidr" { type = string }
variable "internet_gateway_name" { type = string }
variable "public_route_table_name" { type = string }

### SSH key pair (shared by both servers)
variable "ssh_key_pair_name" { type = string }
variable "ssh_public_key" {
  description = "Contents of the .pub file of the key pair"
  type        = string
}

### Identity of the app server
variable "app_iam_role_name" { type = string }
variable "app_iam_policy_name" { type = string }
variable "app_iam_instance_profile_name" { type = string }

### App server
variable "app_instance_name" { type = string }
variable "app_instance_type" { type = string }
variable "app_root_volume_name" { type = string }
variable "app_root_volume_size" { type = number }
variable "app_root_volume_type" { type = string }
variable "app_instance_security_group_name" {
  description = "Name of the instance's own (empty) security group; the rules live in the standalone group app_security_group_name"
  type        = string
}
variable "app_security_group_name" {
  description = "Key in security_groups that is attached to the app server"
  type        = string
}
variable "app_backend_image_tag" { type = string }
variable "app_frontend_image_tag" { type = string }
variable "app_backend_port" { type = number }
variable "app_frontend_port" { type = number }
variable "app_backend_environment" {
  description = "Non-secret settings of the backend container (secrets come from the Secrets Manager secret)"
  type        = list(object({ name = string, value = string }))
}

### Demo server
variable "demo_security_group_name" {
  description = "Key in security_groups that is attached to the demo server"
  type        = string
}

variable "iam_groups" {
  description = "Groups an onboarded IAM user may join, keyed by name, each with the managed policy ARNs it carries"
  type        = map(list(string))
  default     = {}
}
variable "iam_users" {
  description = "IAM users onboarded through ServiceNow, one line each with its one group (the agent adds a user here)"
  type = map(object({
    group = string
  }))
  default = {}
}
