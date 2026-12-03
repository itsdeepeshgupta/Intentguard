### IMPORTANT: THESE VARIABLES NEED TO BE MODIFIED FOR EACH project #######


###########################   VPC   #############################

create_vpc                       = "true"
namevpc                          = "vpc_celebal_opcos"
vpc_cidr                         = "10.10.0.0/26"
private1_subnet_cidr             = "10.10.0.0/27"
private2_subnet_cidr             = "10.10.0.32/28"
private3_subnet_cidr             = "10.10.0.48/28"
enable_nat_gateway               = "false"
enable_vpn_gateway               = "false"
enable_dns_hostnames             = true
enable_dns_support               = true
enable_dhcp_options              = true
dhcp_options_domain_name         = "intentguard.example"
dhcp_options_domain_name_servers = ["10.10.255.1", "10.10.255.2", "10.10.255.3"]


########################### VPC & TGW ########################

ram_resource_share_arn_value_main = "TGW_EMEA"
all_tags_value_main               = {}

###########################   AGENTIC RESOLVER   #############################

region                  = "eu-west-1"
workload_subnet_indexes = [0]
alb_subnet_indexes      = [0, 1, 2]


###########################   ECR   #############################
ecr_repository_names = {
  frontend = "agentic-resolver-ecr-repository-01"
  backend  = "agentic-resolver-ecr-repository-02"
}
ecr_image_tag_mutability = "MUTABLE"
ecr_force_delete         = false
ecr_encryption_type      = "AES256"
ecr_kms_key_arn          = null
ecr_repository_policy    = ""
ecr_tags                 = {}


###########################   SECRETS MANAGER   #############################
secrets_manager_secret_name             = "agentic-resolver-secret-01"
secrets_manager_description             = "Agentic Resolver application secrets"
secrets_manager_kms_key_id              = null
secrets_manager_recovery_window_in_days = 30
secrets_manager_tags                    = {}


###########################   CLOUDWATCH   #############################
cloudwatch_create_log_group   = true
cloudwatch_log_group_name     = "agentic-resolver-cloudwatch-log-group-01"
cloudwatch_retention_in_days  = 7
cloudwatch_kms_key_id         = null
cloudwatch_create_alarm_topic = false
cloudwatch_alarm_topic_name   = "agentic-resolver-sns-topic-01"
cloudwatch_alarms             = {}
cloudwatch_dashboard_name     = ""
cloudwatch_dashboard_body     = ""
cloudwatch_tags               = {}


###########################   DYNAMODB   #############################
dynamodb_tables = {
  user_authentication = {
    hash_key       = "username"
    hash_key_type  = "S"
    range_key      = null
    range_key_type = "S"
    ttl_attribute  = ""
  }
  refresh_token = {
    hash_key       = "token_id"
    hash_key_type  = "S"
    range_key      = null
    range_key_type = "S"
    ttl_attribute  = "ttl"
  }
  incident_tickets = {
    hash_key       = "ticket_id"
    hash_key_type  = "S"
    range_key      = null
    range_key_type = "S"
    ttl_attribute  = ""
  }
  agent_resolver_responses = {
    hash_key       = "ticket_id"
    hash_key_type  = "S"
    range_key      = "resolver_run_id"
    range_key_type = "S"
    ttl_attribute  = ""
  }
  workflow_checkpoints = {
    hash_key       = "workflow_thread_id"
    hash_key_type  = "S"
    range_key      = "checkpoint_id"
    range_key_type = "S"
    ttl_attribute  = "ttl"
  }
  workflow_checkpoint_writes = {
    hash_key       = "task_id"
    hash_key_type  = "S"
    range_key      = "write_index"
    range_key_type = "N"
    ttl_attribute  = "ttl"
  }
}
dynamodb_provisioned_tables = {
  # AIOps: DynamoDB capacity re-applied for agentic-resolver-dynamodb-table-01 (INC00338)
  "agentic-resolver-dynamodb-table-01" = {
    hash_key       = "id"
    hash_key_type  = "S"
    range_key      = null
    range_key_type = "S"
    ttl_attribute  = ""
    read_capacity  = 3
    write_capacity = 3
  }
}
dynamodb_provisioned_billing_mode       = "PROVISIONED"
dynamodb_billing_mode                   = "PAY_PER_REQUEST"
dynamodb_point_in_time_recovery_enabled = true
dynamodb_server_side_encryption_enabled = true
dynamodb_kms_key_arn                    = null
dynamodb_tags                           = {}


###########################   S3   #############################
# AIOps: private access re-applied for agentic-resolver-s3-bucket-01 (INC00354)
s3_bucket_name         = "agentic-resolver-s3-bucket-01"
s3_force_destroy       = false
s3_versioning_status   = "Enabled"
s3_block_public_access = true # true = public access blocked, false = public access allowed
s3_tags                = {}


###########################   EC2   #############################
ec2_create        = true
ec2_instance_name = "agentic-resolver-ec2-instance-01"
# AIOps: EC2 instance type re-applied for agentic-resolver-ec2-instance-01 (INC00083)
ec2_instance_type                     = "t2.micro"
ec2_ami_id                            = "ami-0123456789abcdef0"
ec2_associate_public_ip_address       = false
ec2_metadata_http_endpoint            = "enabled"
ec2_metadata_http_tokens              = "required"
ec2_key_pair_name                     = "agentic-resolver-key-pair-01"
ec2_public_key                        = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDFFvjEdbdl0MM7fACSI8aFnySvMvOxWxsJYvBFJGaMC agentic-resolver-key-pair-01"
ec2_security_group_name               = "agentic-resolver-security-group-01"
ec2_root_volume_name                  = "agentic-resolver-ebs-volume-01"
ec2_root_volume_size                  = 10
ec2_root_volume_type                  = "gp3"
ec2_root_volume_encrypted             = true
ec2_root_volume_delete_on_termination = true
ec2_tags                              = {}
ec2_instance_default_tags = {
  entity           = "global-io"
  application-name = "ai-orchestrator"
  project          = "ai-orchestrator-celebal"
  cost-center      = "cc-000-000"
}
### Inbound rules of the EC2 instance's own security group (the instance is not in the VPC default security group)
ec2_security_group_ingress = {
  SSH  = { port = 22, protocol = "tcp", cidr_blocks = ["10.0.0.0/8"] }
  HTTP = { port = 80, protocol = "tcp", cidr_blocks = ["10.0.0.0/8"] }
}


###########################   SECURITY GROUPS (standalone)   #############################
### One entry per group; the agent opens a port by adding ONE line to security_group_ingress (rule key = <group>/<protocol>-<port>-<cidr>)
security_groups = {
  agentic-resolver-app-sg = { description = "Application security group managed through IntentGuard requests" }
}
security_group_tags = {}
security_group_ingress = {
  "agentic-resolver-app-sg/tcp-443-10-0-0-0-8" = { security_group = "agentic-resolver-app-sg", port = 443, protocol = "tcp", cidr = "10.0.0.0/8" }
}


###########################   IAM   #############################
iam_execution_role_name   = "agentic-resolver-iam-role-01"
iam_task_role_name        = "agentic-resolver-iam-role-02"
iam_task_role_policy_name = "agentic-resolver-iam-policy-01"
iam_tags                  = {}


###########################   ECS FARGATE (shared)   #############################
ecs_cluster_name                      = "agentic-resolver-ecs-cluster-01"
ecs_enable_container_insights         = true
ecs_fargate_base                      = 1
ecs_fargate_weight                    = 100
ecs_fargate_spot_weight               = 0
ecs_assign_public_ip                  = false
ecs_log_retention_in_days             = 30
ecs_enable_execute_command            = false
ecs_enable_deployment_circuit_breaker = true
ecs_tags                              = {}


###########################   ECS SERVICES   #############################
ecs_frontend = {
  service_name          = "agentic-resolver-ecs-service-01"
  task_family           = "agentic-resolver-ecs-task-01"
  container_name        = "agentic-resolver-ecs-container-01"
  image_tag             = "latest"
  container_port        = 8080
  cpu                   = 256
  memory                = 512
  desired_count         = 1
  health_check_grace    = 60
  container_environment = []
  container_secrets     = []
}

ecs_backend = {
  service_name       = "agentic-resolver-ecs-service-02"
  task_family        = "agentic-resolver-ecs-task-02"
  container_name     = "agentic-resolver-ecs-container-02"
  image_tag          = "latest"
  container_port     = 8000
  cpu                = 512
  memory             = 1024
  desired_count      = 1
  health_check_grace = 60
  container_environment = [
    { name = "AWS_REGION", value = "eu-west-1" },
    { name = "ALGORITHM", value = "HS256" },
    { name = "ACCESS_TOKEN_EXPIRE_MINUTES", value = "30" },
    { name = "REFRESH_TOKEN_EXPIRE_DAYS", value = "7" },
    { name = "USER_TABLE_NAME", value = "user_authentication" },
    { name = "REFRESH_TOKEN_TABLE_NAME", value = "refresh_token" },
    { name = "INCIDENT_TICKETS_TABLE_NAME", value = "incident_tickets" },
    { name = "AGENT_RESPONSES_TABLE_NAME", value = "agent_resolver_responses" },
    { name = "CHECKPOINTS_TABLE_NAME", value = "workflow_checkpoints" },
    { name = "CHECKPOINT_WRITES_TABLE_NAME", value = "workflow_checkpoint_writes" },
    { name = "LOG_LEVEL", value = "INFO" },
    { name = "APPLICATION_SOURCE", value = "static" },
    { name = "APPLICATION_TAG_KEY", value = "Application" },
    { name = "APPLICATION_TAG_REGIONS", value = "eu-west-1" },
    { name = "APPLICATION_CATALOG_FILE", value = "app/resources/applications.yaml" },
    { name = "APPLICATIONS_CACHE_SECONDS", value = "800" },
    { name = "CHECKPOINT_TTL_DAYS", value = "30" },
    { name = "SCREENING_ENABLED", value = "true" },
    { name = "EVIDENCE_SOURCES", value = "aws_api,cloudwatch,cloudtrail,terraform_gitlab,ecs" },
    { name = "GITLAB_URL", value = "https://gitlab.com" },
    { name = "GITLAB_PROJECT", value = "example-org/intentguard-terraform" },
    { name = "GITLAB_TARGET_BRANCH", value = "production" },
    { name = "BEDROCK_REGION", value = "eu-west-1" },
    { name = "BEDROCK_MODEL_ID", value = "arn:aws:bedrock:eu-west-1:123456789012:inference-profile/eu.anthropic.claude-sonnet-5-5" },
    { name = "LLM_ENABLED", value = "true" },
  ]
  container_secrets = []
}

### JSON keys inside the Secrets Manager secret (secrets_manager_secret_name) injected into the backend.
### Create these keys in the secret before the backend task starts, or the task fails to launch.
backend_secret_keys = ["SECRET_KEY", "GITLAB_TOKEN"]


###########################   INTERNAL ALB   #############################
alb_name                       = "agentic-resolver-alb-01"
alb_internal                   = true
alb_listener_port              = 443
alb_listener_protocol          = "HTTPS"
alb_certificate_arn            = "arn:aws:acm:eu-west-1:123456789012:certificate/00000000-0000-0000-0000-000000000000"
alb_enable_deletion_protection = true
alb_tags                       = {}

alb_target_groups = {
  frontend = {
    name                 = "agentic-resolver-target-group-03"
    port                 = 8080
    protocol             = "HTTP"
    health_check_path    = "/"
    health_check_matcher = "200-399"
  }
  backend = {
    name                 = "agentic-resolver-target-group-04"
    port                 = 8000
    protocol             = "HTTP"
    health_check_path    = "/"
    health_check_matcher = "200"
  }
}
alb_default_target_group = "frontend"
alb_path_rules = {
  backend_api = {
    priority     = 10
    target_group = "backend"
    paths        = ["/api/*"]
  }
  backend_auth = {
    priority     = 11
    target_group = "backend"
    paths        = ["/auth/*"]
  }
}
alb_security_group_name = "agentic-resolver-security-group-02"
alb_security_group_ingress = {
  HTTPS = { port = 443, protocol = "tcp", cidr_blocks = ["10.0.0.0/8"] }
}


###########################   VPC ENDPOINTS   #############################
vpc_endpoints_name = "agentic-resolver-vpc-endpoint"
vpc_endpoints_interface_services = [
  "ecr.api",
  "ecr.dkr",
  "logs",
  "secretsmanager",
  "bedrock-runtime",
]
vpc_endpoints_private_dns_enabled     = true
vpc_endpoints_tags                    = {}
vpc_endpoints_interface_endpoint_type = "Interface"
vpc_endpoints_gateway_services        = ["dynamodb"]
vpc_endpoints_route_table_ids         = []
vpc_endpoints_gateway_endpoint_type   = "Gateway"
