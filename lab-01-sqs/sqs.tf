# -----------------------------------------------------------------------------
# Dead-letter queue: where pineapple orders go to think about what they did
# -----------------------------------------------------------------------------
resource "aws_sqs_queue" "orders_dlq" {
  name                      = "${local.env}-sqs-${local.reg}-orders-dlq"
  message_retention_seconds = 1209600 # 14 days, the maximum. Give the DLQ time to be investigated.
  sqs_managed_sse_enabled   = true

  tags = {
    Name    = "${local.env}-sqs-${local.reg}-orders-dlq"
    Service = "sqsQueue"
    Purpose = "Dead-letter queue for orders the kitchen refused"
  }
}

# -----------------------------------------------------------------------------
# Main queue: orders waiting patiently for the kitchen
# -----------------------------------------------------------------------------
resource "aws_sqs_queue" "orders" {
  name                       = "${local.env}-sqs-${local.reg}-orders"
  visibility_timeout_seconds = local.visibility_timeout
  message_retention_seconds  = 345600 # 4 days, the default
  receive_wait_time_seconds  = 20     # long polling: fewer empty receives, smaller bill
  sqs_managed_sse_enabled    = true

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.orders_dlq.arn
    maxReceiveCount     = var.max_receive_count
  })

  tags = {
    Name    = "${local.env}-sqs-${local.reg}-orders"
    Service = "sqsQueue"
    Purpose = "Incoming pizza orders waiting for the kitchen"
  }
}

# Only the orders queue may use the DLQ (and redrive back to it)
resource "aws_sqs_queue_redrive_allow_policy" "orders_dlq" {
  queue_url = aws_sqs_queue.orders_dlq.id

  redrive_allow_policy = jsonencode({
    redrivePermission = "byQueue"
    sourceQueueArns   = [aws_sqs_queue.orders.arn]
  })
}
