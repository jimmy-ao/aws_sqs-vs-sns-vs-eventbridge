# aws_sqs-vs-sns-vs-eventbridge

Four Terraform labs about three AWS services that all "just deliver messages", each in its own special way. One queues, one shouts, one routes, and all three bill you. Featuring a pizza shop, a dead-letter queue full of pineapple orders and an inbox you'll regret subscribing.

## The pizza shop

Every lab runs the same fictional business: **Pizza-as-a-Service**. Orders come in, the kitchen cooks them, and some customers insist on pineapple. Each lab adds one messaging service. The last one makes all three work together, and none of them gets to blame the others.

## The series

| # | Article | Lab | What it does |
|---|---------|-----|--------------|
| 1 | Amazon SQS: The Art of Waiting in Line | [`lab-01-sqs`](lab-01-sqs/) | Queue + dead-letter queue + Lambda that rejects pineapple orders |
| 2 | Amazon SNS: Shouting Into Many Mailboxes | [`lab-02-sns`](lab-02-sns/) | Topic fanning out to queues and email, with a filter for VIP orders |
| 3 | Amazon EventBridge: The Event Bus Driver | [`lab-03-eventbridge`](lab-03-eventbridge/) | Custom bus, pattern-matching rules, a scheduler and replay |
| 4 | SQS vs SNS vs EventBridge: Who Carries the Mail? | [`lab-04-combined`](lab-04-combined/) | EventBridge → SNS → SQS → Lambda, end to end |

Article links will show up here once they're published (and not a minute before).

## Repository layout

```
.
├── lab-01-sqs/          # Part 1: the patient one
├── lab-02-sns/          # Part 2: the loud one
├── lab-03-eventbridge/  # Part 3: the picky one
├── lab-04-combined/     # Part 4: the group project
├── modules/             # Shared Terraform modules reused by lab-04
└── docs/                # Architecture diagrams and article covers
```

## Prerequisites

- An AWS account you're allowed to break things in
- Terraform >= 1.6
- AWS CLI v2, configured with a profile that can create SQS, SNS, EventBridge, Lambda, IAM and CloudWatch Logs resources
- An email address you don't mind receiving pizza alerts on (lab 2 onwards)

## Cost

These labs stay within the free tier if you destroy them when you're done. If you forget, the bill will still be small but the guilt will be large. Every lab ends with:

```bash
terraform destroy
```

## Naming

Resources follow `${env}-<type>-${region}-<descriptor>`, e.g. `l-sqs-eun1-orders`. Each one is tagged with `Service` and `Purpose`, so you'll know what to blame in Cost Explorer.

## License

[MIT](LICENSE)
