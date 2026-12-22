output "orders_queue_url" {
  description = "URL of the orders queue."
  value       = aws_sqs_queue.orders.id
}

output "orders_dlq_url" {
  description = "URL of the dead-letter queue."
  value       = aws_sqs_queue.orders_dlq.id
}

output "orders_dlq_arn" {
  description = "ARN of the dead-letter queue (needed to start a redrive)."
  value       = aws_sqs_queue.orders_dlq.arn
}

output "kitchen_function_name" {
  description = "Name of the kitchen Lambda."
  value       = aws_lambda_function.kitchen.function_name
}

output "kitchen_log_group" {
  description = "Log group to tail while the kitchen works."
  value       = aws_cloudwatch_log_group.kitchen.name
}
