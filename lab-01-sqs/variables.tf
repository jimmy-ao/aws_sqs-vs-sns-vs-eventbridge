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

variable "pineapple_tolerance" {
  description = "Whether the kitchen accepts pineapple orders. Flip to true to redrive the DLQ and make peace."
  type        = bool
  default     = false
}

variable "max_receive_count" {
  description = "How many times a message can be received before SQS gives up and moves it to the DLQ."
  type        = number
  default     = 3
}

variable "lambda_timeout" {
  description = "Consumer Lambda timeout in seconds. The queue visibility timeout is derived from it (x6)."
  type        = number
  default     = 10
}
