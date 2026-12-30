variable "region" {
  description = "AWS region to deploy the pizza shop in."
  type        = string
  default     = "eu-north-1"
}

variable "env" {
  description = "Environment prefix used in resource names (l = lab)."
  type        = string
  default     = "l"
}

variable "manager_email" {
  description = "Email address of the shop manager, who wants an email for every pineapple order. Leave empty to skip the email subscription."
  type        = string
  default     = ""
}

variable "accounting_can_receive" {
  description = "Whether the accounting queue allows SNS to deliver to it. Starts false on purpose: someone forgot the queue policy."
  type        = bool
  default     = false
}

variable "vip_threshold" {
  description = "Order total (EUR) from which an order also goes to the VIP kitchen."
  type        = number
  default     = 30
}
