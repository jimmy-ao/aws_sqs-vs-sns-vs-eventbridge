# -----------------------------------------------------------------------------
# One queue per department
# -----------------------------------------------------------------------------
resource "aws_sqs_queue" "department" {
  for_each = local.departments

  name                      = "${local.env}-sqs-${local.reg}-${each.key}"
  message_retention_seconds = 345600 # 4 days
  receive_wait_time_seconds = 20     # long polling
  sqs_managed_sse_enabled   = true   # SSE-SQS works with SNS. A KMS key needs extra work (see article).

  tags = {
    Name    = "${local.env}-sqs-${local.reg}-${each.key}"
    Service = "sqsQueue"
    Purpose = each.value.purpose
  }
}

# -----------------------------------------------------------------------------
# DLQ for SNS deliveries that fail (not for messages that fail processing)
# -----------------------------------------------------------------------------
resource "aws_sqs_queue" "delivery_dlq" {
  name                      = "${local.env}-sqs-${local.reg}-order-placed-dlq"
  message_retention_seconds = 1209600 # 14 days
  sqs_managed_sse_enabled   = true

  tags = {
    Name    = "${local.env}-sqs-${local.reg}-order-placed-dlq"
    Service = "sqsQueue"
    Purpose = "Orders SNS could not deliver to a department"
  }
}

# -----------------------------------------------------------------------------
# Queue policies: without one, SNS is not allowed to write to the queue
# -----------------------------------------------------------------------------
data "aws_iam_policy_document" "allow_topic" {
  for_each = merge(
    { for k, q in aws_sqs_queue.department : k => q.arn if k != "accounting" || var.accounting_can_receive },
    { dlq = aws_sqs_queue.delivery_dlq.arn },
  )

  statement {
    sid       = "AllowOrderPlacedTopic"
    actions   = ["sqs:SendMessage"]
    resources = [each.value]

    principals {
      type        = "Service"
      identifiers = ["sns.amazonaws.com"]
    }

    condition {
      test     = "ArnEquals"
      variable = "aws:SourceArn"
      values   = [aws_sns_topic.order_placed.arn]
    }
  }
}

resource "aws_sqs_queue_policy" "allow_topic" {
  for_each = data.aws_iam_policy_document.allow_topic

  queue_url = each.key == "dlq" ? aws_sqs_queue.delivery_dlq.id : aws_sqs_queue.department[each.key].id
  policy    = each.value.json
}
