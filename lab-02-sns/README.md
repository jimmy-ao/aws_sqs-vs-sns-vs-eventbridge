# Part 2 — Amazon SNS: Shouting Into Many Mailboxes

The pizza shop grows. The kitchen, a new VIP kitchen and the accounting department all want to know about new orders, and the manager wants an email every time someone orders pineapple. One SNS topic, published once, delivers to all of them. Except accounting, because someone forgot its queue policy.

![Lab 2 architecture](../docs/02-sns-architecture.svg)

## What gets deployed

| Resource | Name | Why it's here |
|----------|------|---------------|
| SNS topic | `l-sns-eun1-order-placed` | Where new orders are announced |
| SQS queue | `l-sqs-eun1-kitchen` | Every order, raw delivery |
| SQS queue | `l-sqs-eun1-vip-kitchen` | Orders of 30 EUR or more, with the SNS envelope |
| SQS queue | `l-sqs-eun1-accounting` | Every order... once it has a queue policy |
| SQS queue | `l-sqs-eun1-order-placed-dlq` | Deliveries SNS couldn't make |
| SQS queue policies | — | Allow the topic (and only the topic) to write to each queue |
| SNS subscriptions | — | 3 SQS subscriptions with a DLQ, plus an optional email subscription |

## Prerequisites

- Terraform >= 1.6, AWS CLI v2, `jq`
- AWS credentials that can manage SNS and SQS
- An email address you can open (optional, for the pineapple alerts)
- Cost: zero in practice (free tier: 1 million SNS requests and 1,000 emails per month; deliveries to SQS aren't charged per message)

## Deploy

```bash
cd lab-02-sns
terraform init
terraform apply -var manager_email=you@example.com
```

```
Apply complete! Resources: 12 added, 0 changed, 0 destroyed.
```

(11 without the email.) Then open your inbox and click **Confirm subscription** in the email from AWS Notifications.

## Run the lab

### 1. Publish three orders

```bash
./scripts/publish-orders.sh
```

```
--------------------------
|      PublishBatch      |
+---------+--------------+
| Failed  |  Published   |
+---------+--------------+
|  0      |  3           |
+---------+--------------+
```

### 2. See who got what

```bash
./scripts/check-queues.sh
```

```
== kitchen
  order 2001  total=12.5
  order 2002  total=89
  order 2003  total=14
== vip-kitchen
  [SNS envelope] 2002  (Type=Notification)
== accounting
  (empty)
== delivery DLQ
  order 2001  total=12.5
  order 2002  total=89
  order 2003  total=14
```

The kitchen got everything. The VIP kitchen got only order 2002, wrapped in an SNS envelope. Accounting got nothing, and its orders went to the delivery DLQ. The manager got one email, for order 2003.

### 3. Fix accounting, publish again

```bash
terraform apply -var manager_email=you@example.com -var accounting_can_receive=true
./scripts/publish-orders.sh
./scripts/check-queues.sh
```

Accounting now gets all three orders, and the delivery DLQ stays empty.

## Cleanup

```bash
terraform destroy -var manager_email=you@example.com
```

If you never confirmed the email subscription, Terraform can't unsubscribe it (SNS refuses), so it just forgets it. Deleting the topic removes it anyway, and SNS deletes unconfirmed subscriptions on its own after 48 hours.

## Variables

| Name | Default | Description |
|------|---------|-------------|
| `region` | `eu-north-1` | Region to deploy in |
| `env` | `l` | Environment prefix in resource names |
| `manager_email` | `""` | Email for pineapple alerts (empty = no email subscription) |
| `accounting_can_receive` | `false` | Whether the accounting queue has a policy allowing SNS |
| `vip_threshold` | `30` | Order total (EUR) from which the VIP kitchen gets it too |
