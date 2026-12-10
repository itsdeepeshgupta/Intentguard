variable "groups" {
  description = "The groups users may join, keyed by group name, each with the managed policy ARNs attached to it"
  type        = map(list(string))
}

variable "users" {
  description = "IAM users, keyed by user name, each with its ONE group, e.g. { \"alice\" = { group = \"intentguard-readonly\" } }"
  type = map(object({
    group = string
  }))
  default = {}

  validation {
    condition     = alltrue([for u in values(var.users) : contains(keys(var.groups), u.group)])
    error_message = "Every user's group must be one of the groups defined in var.groups."
  }
}

variable "path" {
  description = "IAM path of the groups and users"
  type        = string
  default     = "/intentguard/"
}

variable "tags" {
  type    = map(string)
  default = {}
}
