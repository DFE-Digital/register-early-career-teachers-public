variable "hosted_zone" {
  type    = map(any)
  default = {}
}

variable "rate_limit_max" {
  type    = string
  default = null
}

variable "rate_limit" {
  type = list(object({
    agent          = string
    priority       = number
    duration       = number
    limit          = number
    operator       = string
    match_values   = list(string)
    enabled        = optional(bool)
    match_variable = optional(string)
    selector       = optional(string)
    type           = optional(string)
    action         = optional(string)
  }))
  default = []
}

variable "allow_aks" {
  type    = bool
  default = false
}

variable "block_ip" {
  type    = bool
  default = false
}
