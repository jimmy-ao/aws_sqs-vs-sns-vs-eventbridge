# Part 1 — Amazon SQS: The Art of Waiting in Line

The pizza shop opens. Orders land in an SQS queue, a Lambda "kitchen" cooks them, and anything with pineapple gets rejected until SQS gives up and parks it in a dead-letter queue. Then you change your mind about pineapple and send the orders back.

![Lab 1 architecture](../docs/01-sqs-architecture.svg)

## What gets deployed

| Resource | Name | Why it's here |
|----------|------|---------------|
| SQS queue | `l-sqs-eun1-orders` | Orders waiting for the kitchen |
| SQS queue | `l-sqs-eun1-orders-dlq` | Orders the kitchen refused 3 times |
| Lambda function | `l-lambda-eun1-kitchen` | Cooks orders, refuses pineapple |
| Event source mapping | — | Lets Lambda poll the queue |
| IAM role + inline policy | `l-iam-eun1-kitchen` | Consume the queue, write logs. Nothing else |
| CloudWatch log group | `/aws/lambda/l-lambda-eun1-kitchen` | Where the chef complains |

Settings worth knowing:

- **Long polling (20 s):** the kitchen waits for orders instead of asking "anything?" a thousand times per minute (and paying for each "no").
- **Visibility timeout = 6 × Lambda timeout (60 s):** AWS's recommendation when Lambda polls the queue. Lower, and the same order can be cooked twice.
- **`maxReceiveCount = 3`:** three strikes and the order goes to the DLQ.
- **`ReportBatchItemFailures`:** only the pineapple orders are retried, not the whole batch of 5.

## Prerequisites

- Terraform >= 1.6 and AWS CLI v2
- AWS credentials that can manage SQS, Lambda, IAM and CloudWatch Logs
- Cost: well within the free tier for this lab, as long as you destroy it afterwards

## Deploy

```bash
cd lab-01-sqs
terraform init
terraform apply
```

Expected end of output:

```
Apply complete! Resources: 8 added, 0 changed, 0 destroyed.

Outputs:

kitchen_function_name = "l-lambda-eun1-kitchen"
kitchen_log_group = "/aws/lambda/l-lambda-eun1-kitchen"
orders_dlq_arn = "arn:aws:sqs:eu-north-1:123456789012:l-sqs-eun1-orders-dlq"
orders_dlq_url = "https://sqs.eu-north-1.amazonaws.com/123456789012/l-sqs-eun1-orders-dlq"
orders_queue_url = "https://sqs.eu-north-1.amazonaws.com/123456789012/l-sqs-eun1-orders"
```

## Run the lab

### 1. Open the shop

In a second terminal, follow the kitchen:

```bash
aws logs tail "$(terraform output -raw kitchen_log_group)" --follow --region eu-north-1
```

### 2. Send five orders (two with pineapple)

```bash
./scripts/send-orders.sh
```

```
-------------------
|SendMessageBatch |
+---------+-------+
| Failed  | Sent  |
+---------+-------+
|  0      |  5    |
+---------+-------+
```

In the logs (timestamps and request IDs trimmed), three orders get cooked straight away and the two pineapple orders are refused:

```
[INFO]    Cooked order 1001: tomato, mozzarella, basil
[WARNING] Attempt 1: order 1002 has pineapple. The chef refuses.
[INFO]    Cooked order 1003: mushrooms, ham
[WARNING] Attempt 1: order 1004 has pineapple. The chef refuses.
[INFO]    Cooked order 1005: pepperoni
```

### 3. Watch SQS lose patience

The refused orders come back every 60 seconds (the visibility timeout). After the third refusal, about 3 minutes after you sent them, they move to the DLQ:

```bash
aws sqs get-queue-attributes --region eu-north-1 \
  --queue-url "$(terraform output -raw orders_dlq_url)" \
  --attribute-names ApproximateNumberOfMessages
```

```json
{
    "Attributes": {
        "ApproximateNumberOfMessages": "2"
    }
}
```

### 4. Redrive without changing anything (for science)

```bash
./scripts/redrive-dlq.sh
```

The two orders go back to the main queue, get refused three more times, and land in the DLQ again. A redrive doesn't fix anything, it just gives the bug another chance.

### 5. Make peace with pineapple, then redrive

```bash
terraform apply -var pineapple_tolerance=true
./scripts/redrive-dlq.sh
```

```
[INFO]    Cooked order 1002: ham, pineapple
[INFO]    Cooked order 1004: pineapple, jalapeno
```

DLQ empty, customers fed, chef's dignity gone.

## Cleanup

```bash
terraform destroy
```

Messages still in the queues are deleted along with them.

## Variables

| Name | Default | Description |
|------|---------|-------------|
| `region` | `eu-north-1` | Region to deploy in |
| `env` | `l` | Environment prefix in resource names |
| `pineapple_tolerance` | `false` | Whether the kitchen accepts pineapple |
| `max_receive_count` | `3` | Receives before a message goes to the DLQ |
| `lambda_timeout` | `10` | Lambda timeout in seconds; visibility timeout is 6x this |
