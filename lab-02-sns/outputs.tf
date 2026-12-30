output "topic_arn" {
  description = "ARN of the order-placed topic."
  value       = aws_sns_topic.order_placed.arn
}

output "queue_urls" {
  description = "URL of each department queue."
  value       = { for k, q in aws_sqs_queue.department : k => q.id }
}

output "delivery_dlq_url" {
  description = "URL of the queue that catches failed SNS deliveries."
  value       = aws_sqs_queue.delivery_dlq.id
}
