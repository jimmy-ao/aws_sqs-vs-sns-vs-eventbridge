#!/usr/bin/env bash
# Moves every message from the DLQ back to its source queue (the orders queue).
# Run it after `terraform apply -var pineapple_tolerance=true`, or the
# pineapple orders will simply walk back into the DLQ.
set -euo pipefail

cd "$(dirname "$0")/.."

DLQ_ARN="$(terraform output -raw orders_dlq_arn)"
REGION="$(echo "$DLQ_ARN" | cut -d: -f4)"

aws sqs start-message-move-task \
  --region "$REGION" \
  --source-arn "$DLQ_ARN" \
  --output json

echo "Redrive started. Check progress with:"
echo "  aws sqs list-message-move-tasks --region $REGION --source-arn $DLQ_ARN"
