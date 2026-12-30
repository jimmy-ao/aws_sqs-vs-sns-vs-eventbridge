#!/usr/bin/env bash
# Publishes three pizza orders to the order-placed topic.
# One is cheap, one is VIP, one has pineapple. Everyone gets what they subscribed to.
set -euo pipefail

cd "$(dirname "$0")/.."

TOPIC_ARN="$(terraform output -raw topic_arn)"
REGION="$(echo "$TOPIC_ARN" | cut -d: -f4)"

entries='[
  {"Id":"2001","Message":"{\"orderId\":\"2001\",\"toppings\":[\"tomato\",\"mozzarella\"],\"total\":12.5}"},
  {"Id":"2002","Message":"{\"orderId\":\"2002\",\"toppings\":[\"truffle\",\"burrata\",\"gold leaf\"],\"total\":89}"},
  {"Id":"2003","Message":"{\"orderId\":\"2003\",\"toppings\":[\"ham\",\"pineapple\"],\"total\":14}"}
]'

aws sns publish-batch \
  --region "$REGION" \
  --topic-arn "$TOPIC_ARN" \
  --publish-batch-request-entries "$entries" \
  --query '{Published: length(Successful), Failed: length(Failed || `[]`)}' \
  --output table
