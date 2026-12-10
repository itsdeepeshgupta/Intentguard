### IMPORTANT: THESE VARIABLES NEED TO BE MODIFIED FOR EACH project #######

region = "ap-south-1"

default_tags = {
  Project     = "IntentGuard"
  Environment = "production"
  Owner       = "intentguard"
  ManagedBy   = "terraform"
}


###########################   NETWORK   #############################
vpc_name                = "intentguard-prod-vpc"
vpc_cidr                = "10.0.0.0/16"
public_subnet_name      = "intentguard-prod-public-a"
public_subnet_cidr      = "10.0.1.0/24"
internet_gateway_name   = "intentguard-prod-igw"
public_route_table_name = "intentguard-prod-public-rt"


###########################   SSH KEY PAIR (shared by both servers)   #############################
ssh_key_pair_name = "intentguard-prod-key"
ssh_public_key    = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPt3u2GA+5SYskplarxsAPvT46lQ5JodWbNStkVguzZJ intentguard-prod-key"


###########################   ECR   #############################
ecr_repository_names = {
  frontend = "intentguard-frontend"
  backend  = "intentguard-backend"
}
ecr_image_tag_mutability = "MUTABLE"
ecr_force_delete         = false
ecr_encryption_type      = "AES256"
ecr_kms_key_arn          = null
ecr_repository_policy    = ""
ecr_tags                 = {}


###########################   SECRETS MANAGER   #############################
# JSON secret read by the app server at boot. Keys to add by hand after the first apply:
# SECRET_KEY, SERVICENOW_INSTANCE_URL, SERVICENOW_*_USERNAME / SERVICENOW_*_PASSWORD, GITHUB_TOKEN
secrets_manager_secret_name             = "intentguard-prod/app-config"
secrets_manager_description             = "IntentGuard application secrets (ServiceNow URL and credentials, GitHub token)"
secrets_manager_kms_key_id              = null
secrets_manager_recovery_window_in_days = 30
secrets_manager_tags                    = {}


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
    range_key_type = "S"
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
s3_bucket_name         = "intentguard-prod-data-767397962477"
s3_force_destroy       = false
s3_versioning_status   = "Enabled"
s3_block_public_access = true # true = public access blocked, false = public access allowed
s3_tags                = {}



###########################   IAM (app server)   #############################
app_iam_role_name             = "intentguard-prod-app-role"
app_iam_policy_name           = "intentguard-prod-app-policy"
app_iam_instance_profile_name = "intentguard-prod-app-profile"


###########################   APP SERVER (runs the frontend and backend)   #############################
app_instance_name                = "intentguard-prod-app"
app_instance_type                = "t3.medium"
app_root_volume_name             = "intentguard-prod-app-root"
app_root_volume_size             = 30
app_root_volume_type             = "gp3"
app_instance_security_group_name = "intentguard-prod-app-instance-sg"
app_security_group_name          = "intentguard-app-sg"
app_backend_image_tag            = "latest"
app_frontend_image_tag           = "latest"
app_backend_port                 = 8000
app_frontend_port                = 8080
app_backend_environment = [
  { name = "AWS_REGION", value = "ap-south-1" },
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
  { name = "APPLICATION_TAG_REGIONS", value = "ap-south-1" },
  { name = "APPLICATION_CATALOG_FILE", value = "app/resources/applications.yaml" },
  { name = "APPLICATIONS_CACHE_SECONDS", value = "800" },
  { name = "CHECKPOINT_TTL_DAYS", value = "30" },
  { name = "SCREENING_ENABLED", value = "true" },
  { name = "EVIDENCE_SOURCES", value = "aws_api,cloudwatch,cloudtrail,terraform_github" },
  { name = "TICKET_BACKEND", value = "servicenow" },
  { name = "BEDROCK_REGION", value = "ap-south-1" },
  { name = "BEDROCK_MODEL_ID", value = "in.anthropic.claude-haiku-4-5-20251001-v1:0" },
  { name = "LLM_ENABLED", value = "true" },
]


###########################   DEMO SERVER (target of the security group demo)   #############################
ec2_create        = true
ec2_instance_name = "intentguard-prod-demo"
ec2_instance_type = "t3.micro"
# Both servers use the newest Ubuntu 24.04 LTS image from Canonical, looked up by name (ec2_ami_id = null)
ec2_ami_id                            = null
ec2_ami_name_filter                   = "ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"
ec2_ami_owners                        = ["099720109477"]
ec2_associate_public_ip_address       = true
ec2_metadata_http_endpoint            = "enabled"
ec2_metadata_http_tokens              = "required"
ec2_security_group_name               = "intentguard-prod-demo-instance-sg"
ec2_root_volume_name                  = "intentguard-prod-demo-root"
ec2_root_volume_size                  = 8
ec2_root_volume_type                  = "gp3"
ec2_root_volume_encrypted             = true
ec2_root_volume_delete_on_termination = true
ec2_tags                              = {}
### The instance's own group stays empty; the rules live in the standalone group below
ec2_security_group_ingress = {}
demo_security_group_name   = "intentguard-demo-sg"


###########################   SECURITY GROUPS (standalone)   #############################
### One entry per group; the agent opens a port by adding ONE line to security_group_ingress (rule key = <group>/<protocol>-<port>-<cidr>)
security_groups = {
  intentguard-app-sg  = { description = "IntentGuard app server: web port and SSH" }
  intentguard-demo-sg = { description = "Demo server: empty at first, ports are opened through ServiceNow requests" }
}
security_group_tags = {}
security_group_ingress = {
  "intentguard-app-sg/tcp-80-0-0-0-0-0"           = { security_group = "intentguard-app-sg", port = 80, protocol = "tcp", cidr = "0.0.0.0/0" }
  "intentguard-app-sg/tcp-22-49-36-241-139-32"    = { security_group = "intentguard-app-sg", port = 22, protocol = "tcp", cidr = "49.36.241.139/32" }
  "intentguard-demo-sg/tcp-8080-10-0-0-0-16"      = { security_group = "intentguard-demo-sg", port = 8080, protocol = "tcp", cidr = "10.0.0.0/16" }
  "intentguard-demo-sg/tcp-9090-10-0-0-0-16"      = { security_group = "intentguard-demo-sg", port = 9090, protocol = "tcp", cidr = "10.0.0.0/16" }
  "intentguard-demo-sg/tcp-3000-49-36-241-139-32" = { security_group = "intentguard-demo-sg", port = 3000, protocol = "tcp", cidr = "49.36.241.139/32" }
}

##### IAM USERS (UC-06) #####
# Groups an onboarded user may join. Keep these names in step with IAM_ALLOWED_GROUPS in the backend .env and with
# the iam_group choices of the ServiceNow "IAM User Onboarding" catalog item.
iam_groups = {
  "intentguard-readonly" = ["arn:aws:iam::aws:policy/ReadOnlyAccess"]
  "intentguard-support"  = ["arn:aws:iam::aws:policy/AWSSupportAccess"]
  "intentguard-billing"  = ["arn:aws:iam::aws:policy/job-function/Billing"]
}

# One line per user, added by the agent after approval: "alice" = { group = "intentguard-readonly" }
iam_users = {
  "deepesh.gupta" = { group = "intentguard-support" }
}
