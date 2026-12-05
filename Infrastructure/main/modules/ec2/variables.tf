variable "create" {
  description = "false skips the instance, key pair and SSH security group"
  type        = bool
  default     = true
}

variable "instance_name" {
  description = "Name tag of the instance"
  type        = string
}

variable "instance_type" {
  type = string
}

variable "ami_id" {
  description = "Exact AMI ID to use; when set, ami_name_filter and ami_owners are ignored"
  type        = string
  default     = null
}

variable "ami_name_filter" {
  description = "AMI name pattern; the newest match is used when the instance is created. Only used when ami_id is null"
  type        = string
  default     = null
}

variable "ami_owners" {
  description = "AMI owners searched by the name filter, e.g. [\"amazon\"]. Only used when ami_id is null"
  type        = list(string)
  default     = []
}

variable "vpc_id" {
  type = string
}

variable "subnet_id" {
  description = "Subnet the instance is placed in"
  type        = string
}

variable "security_group_ids" {
  description = "Existing security groups attached to the instance in addition to its own security group; empty = only its own"
  type        = list(string)
}

variable "associate_public_ip_address" {
  type = bool
}

variable "metadata_http_endpoint" {
  description = "Instance metadata service: enabled or disabled"
  type        = string
}

variable "metadata_http_tokens" {
  description = "required = IMDSv2 only, optional = IMDSv1 allowed"
  type        = string
}

variable "key_pair_name" {
  description = "Name of the key pair this module creates from public_key (not needed with existing_key_pair_name)"
  type        = string
  default     = null
}

variable "public_key" {
  description = "OpenSSH public key for the key pair; null creates the instance without a key pair"
  type        = string
  default     = null
}

variable "security_group_name" {
  description = "Name of the instance's own security group"
  type        = string
}

variable "ingress_rules" {
  description = "Inbound rules of the instance's security group, keyed by rule description, e.g. { SSH = { port = 22, protocol = \"tcp\", cidr_blocks = [\"10.0.0.0/8\"] } }"
  type = map(object({
    port        = number
    protocol    = string
    cidr_blocks = list(string)
  }))
}

variable "root_volume_name" {
  type = string
}

variable "root_volume_size" {
  description = "Root volume size in GiB"
  type        = number
}

variable "root_volume_type" {
  type = string
}

variable "root_volume_encrypted" {
  type = bool
}

variable "root_volume_delete_on_termination" {
  type = bool
}

variable "tags" {
  type = map(string)
}

### Optional components. Every default keeps the instance exactly as it was before these existed.
variable "iam_instance_profile" {
  description = "Instance profile attached to the instance (for example one that allows SSM); null = none"
  type        = string
  default     = null
}

variable "monitoring" {
  description = "true = detailed (1 minute) CloudWatch monitoring"
  type        = bool
  default     = false
}

variable "ebs_optimized" {
  description = "null = the instance type's default"
  type        = bool
  default     = null
}

variable "user_data" {
  description = "Start-up script; changing it replaces the instance. null = none"
  type        = string
  default     = null
}

variable "disable_api_termination" {
  description = "true = termination protection"
  type        = bool
  default     = false
}

variable "extra_volumes" {
  description = "Additional data volumes keyed by name, e.g. { data = { size = 50, type = \"gp3\", encrypted = true, device_name = \"/dev/sdf\" } }"
  type = map(object({
    size        = number
    type        = string
    encrypted   = bool
    device_name = string
  }))
  default = {}
}

variable "allocate_elastic_ip" {
  description = "true = allocate an Elastic IP and attach it to the instance"
  type        = bool
  default     = false
}

variable "existing_key_pair_name" {
  description = "Name of a key pair that already exists (created once and shared by several instances); null = use public_key"
  type        = string
  default     = null
}
