#!/usr/bin/env bash
# Sends a batch of pizza orders to the orders queue.
# Two of them contain pineapple. You know what happens next.
set -euo pipefail

cd "$(dirname "$0")/.."

QUEUE_URL="$(terraform output -raw orders_queue_url)"
REGION="$(echo "$QUEUE_URL" | cut -d. -f2)"

entries='[
  {"Id":"1","MessageBody":"{\"orderId\":\"1001\",\"toppings\":[\"tomato\",\"mozzarella\",\"basil\"]}"},
  {"Id":"2","MessageBody":"{\"orderId\":\"1002\",\"toppings\":[\"ham\",\"pineapple\"]}"},
  {"Id":"3","MessageBody":"{\"orderId\":\"1003\",\"toppings\":[\"mushrooms\",\"ham\"]}"},
  {"Id":"4","MessageBody":"{\"orderId\":\"1004\",\"toppings\":[\"pineapple\",\"jalapeno\"]}"},
  {"Id":"5","MessageBody":"{\"orderId\":\"1005\",\"toppings\":[\"pepperoni\"]}"}
]'

aws sqs send-message-batch \
  --region "$REGION" \
  --queue-url "$QUEUE_URL" \
  --entries "$entries" \
  --query '{Sent: length(Successful), Failed: length(Failed || `[]`)}' \
  --output table
