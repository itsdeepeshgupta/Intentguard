variable "create_cluster" {
  description = "Whether to create a new ECS cluster"
  type        = bool
  default     = true
}

variable "cluster_name" {
  description = "Name of the ECS cluster to create (or look up if create_cluster is false)"
  type        = string
}

variable "existing_cluster_id" {
  description = "ID/ARN of an existing ECS cluster, used when create_cluster is false"
  type        = string
  default     = null
}

variable "enable_container_insights" {
  description = "Enable CloudWatch Container Insights for the cluster"
  type        = bool
  default     = true
}

variable "fargate_base" {
  description = "Minimum number of tasks guaranteed to run on standard FARGATE before FARGATE_SPOT is used"
  type        = number
  default     = 1
}

variable "fargate_weight" {
  description = "Relative weight for the standard FARGATE capacity provider in the default strategy"
  type        = number
  default     = 100
}

variable "fargate_spot_weight" {
  description = "Relative weight for the FARGATE_SPOT capacity provider in the default strategy. Raise this to shift tasks onto Spot for cost savings"
  type        = number
  default     = 0
}

variable "service_name" {
  description = "Name of the ECS service that the pipeline will create. Used to name the security group and the log group"
  type        = string
}

variable "container_port" {
  description = "Port the deployed container listens on"
  type        = number
}

variable "security_group_ids" {
  description = "Security group IDs attached to the service"
  type        = list(string)
}


variable "log_retention_in_days" {
  description = "CloudWatch log retention for the container logs the pipeline's task definition will write to"
  type        = number
  default     = 30
}

variable "container_name" {
  description = "Name of the container in the task definition. Defaults to service_name when empty"
  type        = string
  default     = ""
}

variable "container_image" {
  description = "Bootstrap container image used the first time the task definition is created. The deployment pipeline registers new revisions pointing at real images pushed to ECR afterwards - this value is not kept in sync by Terraform beyond initial creation"
  type        = string
  default     = "public.ecr.aws/nginx/nginx:1.27"
}

variable "host_port" {
  description = "Host port to map to the container port. Defaults to container_port (required to match it in awsvpc mode)"
  type        = number
  default     = null
}

variable "cpu" {
  description = "Fargate task CPU units"
  type        = number
  default     = 256
}

variable "memory" {
  description = "Fargate task memory (MiB)"
  type        = number
  default     = 512
}

variable "desired_count" {
  description = "Desired number of running tasks"
  type        = number
  default     = 1
}

variable "subnet_ids" {
  description = "Subnet IDs the service tasks are deployed into"
  type        = list(string)
}

variable "assign_public_ip" {
  description = "Whether to assign a public IP to the tasks"
  type        = bool
  default     = false
}

variable "container_environment" {
  description = "List of environment variables, e.g. [{ name = \"ENV\", value = \"prod\" }]"
  type = list(object({
    name  = string
    value = string
  }))
  default = []
}

variable "container_secrets" {
  description = "List of secrets injected from Secrets Manager/SSM, e.g. [{ name = \"DB_PASSWORD\", valueFrom = \"<secret arn>\" }]"
  type = list(object({
    name      = string
    valueFrom = string
  }))
  default = []
}

variable "enable_execute_command" {
  description = "Enable ECS Exec for the service"
  type        = bool
  default     = false
}

variable "health_check_grace_period_seconds" {
  description = "Grace period before failed health checks count against the service"
  type        = number
  default     = 0
}

variable "enable_deployment_circuit_breaker" {
  description = "Automatically roll back a deployment if it fails to stabilize"
  type        = bool
  default     = true
}



variable "tags" {
  description = "Tags to apply to taggable resources"
  type        = map(string)
  default     = {}
}



variable "task_definition_family" {
  description = "Task definition family. Defaults to service_name when null"
  type        = string
  default     = null
}



variable "enable_load_balancer" {
  description = "Register the service with target_group_arn. Must be known at plan time"
  type        = bool
  default     = false
}

variable "target_group_arn" {
  description = "ALB target group the service registers its tasks with when enable_load_balancer is true"
  type        = string
  default     = null
}

variable "execution_role_arn" {
  description = "ARN of an existing ECS task execution role (created outside Terraform). Required by Fargate for the awslogs log driver and private ECR image pulls"
  type        = string
  default     = null
}

variable "task_role_arn" {
  description = "ARN of an existing ECS task role (created outside Terraform) used by the application at runtime. Optional"
  type        = string
  default     = null
}

variable "enable_log_configuration" {
  description = "Configure the awslogs log driver on the container. Requires execution_role_arn. Must be known at plan time"
  type        = bool
  default     = false
}

variable "region" {
  description = "AWS region used by the awslogs driver"
  type        = string
}
