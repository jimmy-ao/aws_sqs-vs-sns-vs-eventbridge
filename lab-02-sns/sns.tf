# -----------------------------------------------------------------------------
# The topic: one place to shout "new order!"
# -----------------------------------------------------------------------------
resource "aws_sns_topic" "order_placed" {
  name = "${local.env}-sns-${local.reg}-order-placed"

  tags = {
    Name    = "${local.env}-sns-${local.reg}-order-placed"
    Service = "snsTopic"
    Purpose = "Announces every new pizza order to whoever subscribed"
  }
}

# -----------------------------------------------------------------------------
# Subscriptions
# -----------------------------------------------------------------------------

# Kitchen: every order, raw (just the order JSON, no SNS envelope)
resource "aws_sns_topic_subscription" "kitchen" {
  topic_arn            = aws_sns_topic.order_placed.arn
  protocol             = "sqs"
  endpoint             = aws_sqs_queue.department["kitchen"].arn
  raw_message_delivery = true
  redrive_policy       = jsonencode({ deadLetterTargetArn = aws_sqs_queue.delivery_dlq.arn })
}

# VIP kitchen: only orders >= vip_threshold, filtered on the message body.
# Raw delivery is OFF on purpose, so you can see the SNS envelope.
resource "aws_sns_topic_subscription" "vip_kitchen" {
  topic_arn            = aws_sns_topic.order_placed.arn
  protocol             = "sqs"
  endpoint             = aws_sqs_queue.department["vip-kitchen"].arn
  raw_message_delivery = false
  filter_policy_scope  = "MessageBody"
  filter_policy = jsonencode({
    total = [{ numeric = [">=", var.vip_threshold] }]
  })
  redrive_policy = jsonencode({ deadLetterTargetArn = aws_sqs_queue.delivery_dlq.arn })
}

# Accounting: every order, raw. Its queue policy is missing until you fix it.
resource "aws_sns_topic_subscription" "accounting" {
  topic_arn            = aws_sns_topic.order_placed.arn
  protocol             = "sqs"
  endpoint             = aws_sqs_queue.department["accounting"].arn
  raw_message_delivery = true
  redrive_policy       = jsonencode({ deadLetterTargetArn = aws_sqs_queue.delivery_dlq.arn })
}

# Manager: an email for every pineapple order (optional)
resource "aws_sns_topic_subscription" "manager" {
  count = var.manager_email == "" ? 0 : 1

  topic_arn           = aws_sns_topic.order_placed.arn
  protocol            = "email"
  endpoint            = var.manager_email
  filter_policy_scope = "MessageBody"
  filter_policy = jsonencode({
    toppings = ["pineapple"]
  })
}
