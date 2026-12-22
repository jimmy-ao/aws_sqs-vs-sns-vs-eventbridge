locals {
  kitchen_name = "${local.env}-lambda-${local.reg}-kitchen"
}

data "archive_file" "kitchen" {
  type        = "zip"
  source_file = "${path.module}/src/kitchen.py"
  output_path = "${path.module}/build/kitchen.zip"
}

# -----------------------------------------------------------------------------
# Logs
# -----------------------------------------------------------------------------
resource "aws_cloudwatch_log_group" "kitchen" {
  name              = "/aws/lambda/${local.kitchen_name}"
  retention_in_days = 7

  tags = {
    Name    = "/aws/lambda/${local.kitchen_name}"
    Service = "logsLogGroup"
    Purpose = "Kitchen Lambda logs, including complaints about pineapple"
  }
}

# -----------------------------------------------------------------------------
# IAM
# -----------------------------------------------------------------------------
data "aws_iam_policy_document" "kitchen_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "kitchen" {
  name               = "${local.env}-iam-${local.reg}-kitchen"
  assume_role_policy = data.aws_iam_policy_document.kitchen_assume.json

  tags = {
    Name    = "${local.env}-iam-${local.reg}-kitchen"
    Service = "iamRole"
    Purpose = "Execution role for the kitchen Lambda"
  }
}

data "aws_iam_policy_document" "kitchen" {
  statement {
    sid = "ConsumeOrders"
    actions = [
      "sqs:ReceiveMessage",
      "sqs:DeleteMessage",
      "sqs:GetQueueAttributes",
      "sqs:ChangeMessageVisibility",
    ]
    resources = [aws_sqs_queue.orders.arn]
  }

  statement {
    sid       = "WriteLogs"
    actions   = ["logs:CreateLogStream", "logs:PutLogEvents"]
    resources = ["${aws_cloudwatch_log_group.kitchen.arn}:*"]
  }
}

resource "aws_iam_role_policy" "kitchen" {
  name   = "${local.env}-iampol-${local.reg}-kitchen"
  role   = aws_iam_role.kitchen.id
  policy = data.aws_iam_policy_document.kitchen.json
}

# -----------------------------------------------------------------------------
# The kitchen
# -----------------------------------------------------------------------------
resource "aws_lambda_function" "kitchen" {
  function_name    = local.kitchen_name
  role             = aws_iam_role.kitchen.arn
  runtime          = "python3.13"
  architectures    = ["arm64"]
  handler          = "kitchen.handler"
  filename         = data.archive_file.kitchen.output_path
  source_code_hash = data.archive_file.kitchen.output_base64sha256
  timeout          = var.lambda_timeout
  memory_size      = 128

  environment {
    variables = {
      PINEAPPLE_TOLERANCE = tostring(var.pineapple_tolerance)
    }
  }

  depends_on = [aws_cloudwatch_log_group.kitchen, aws_iam_role_policy.kitchen]

  tags = {
    Name    = local.kitchen_name
    Service = "lambdaFunction"
    Purpose = "Consumes pizza orders from SQS and rejects pineapple"
  }
}

resource "aws_lambda_event_source_mapping" "kitchen_orders" {
  event_source_arn                   = aws_sqs_queue.orders.arn
  function_name                      = aws_lambda_function.kitchen.arn
  batch_size                         = 5
  maximum_batching_window_in_seconds = 1

  # Only failed messages go back to the queue, not the whole batch
  function_response_types = ["ReportBatchItemFailures"]

  tags = {
    Name    = "${local.env}-esm-${local.reg}-kitchen-orders"
    Service = "lambdaEventSourceMapping"
    Purpose = "Lets the kitchen poll the orders queue"
  }
}
