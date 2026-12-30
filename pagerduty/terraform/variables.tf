variable "pagerduty_token" {
  description = "PagerDuty API token"
  type        = string
  sensitive   = true
}

variable "team_name" {
  description = "Name of the engineering team"
  type        = string
  default     = "Platform Engineering"
}

variable "users" {
  description = "List of on-call users"
  type = list(object({
    name  = string
    email = string
    role  = string
  }))

  validation {
    condition = alltrue([
      for n in ["oncall-primary", "oncall-secondary", "oncall-manager"] : contains([for u in var.users : u.name], n)
    ])
    error_message = "users must contain the names oncall-primary, oncall-secondary and oncall-manager, which the schedules refer to."
  }

  default = [
    {
      name  = "oncall-primary"
      email = "oncall-primary@example.com"
      role  = "user"
    },
    {
      name  = "oncall-secondary"
      email = "oncall-secondary@example.com"
      role  = "user"
    },
    {
      name  = "oncall-manager"
      email = "oncall-manager@example.com"
      role  = "user"
    }
  ]
}

variable "timezone" {
  description = "Timezone for schedules"
  type        = string
  default     = "America/Sao_Paulo"
}

variable "maintenance_window" {
  description = "Optional planned maintenance window in RFC 3339. It must end in the future, or PagerDuty rejects it."
  type = object({
    start_time = string
    end_time   = string
  })
  default = null
}
