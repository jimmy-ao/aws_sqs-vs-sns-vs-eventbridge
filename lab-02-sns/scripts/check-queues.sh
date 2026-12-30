#!/usr/bin/env bash
# Shows which orders each department received, then deletes them
# (so the next run starts clean). Also checks the delivery DLQ.
set -euo pipefail

cd "$(dirname "$0")/.."

REGION="$(terraform output -raw topic_arn | cut -d: -f4)"

read_queue() {
  local name="$1" url="$2" found=0
  echo "== ${name}"
  while :; do
    msgs="$(aws sqs receive-message --region "$REGION" --queue-url "$url" \
      --max-number-of-messages 10 --wait-time-seconds 2 --output json)"
    count="$(echo "$msgs" | jq '.Messages // [] | length')"
    [ "$count" -eq 0 ] && break
    found=1
    echo "$msgs" | jq -r '.Messages[] | .Body
      | (try fromjson catch .)
      | if type == "object" and has("Type") then "  [SNS envelope] " + (.Message | fromjson | .orderId) + "  (Type=" + .Type + ")"
        elif type == "object" then "  order " + .orderId + "  total=" + (.total|tostring)
        else "  " + . end'
    echo "$msgs" | jq -r '.Messages[].ReceiptHandle' | while read -r rh; do
      aws sqs delete-message --region "$REGION" --queue-url "$url" --receipt-handle "$rh"
    done
  done
  [ "$found" -eq 0 ] && echo "  (empty)"
  return 0
}

for dept in kitchen vip-kitchen accounting; do
  read_queue "$dept" "$(terraform output -json queue_urls | jq -r --arg d "$dept" '.[$d]')"
done
read_queue "delivery DLQ" "$(terraform output -raw delivery_dlq_url)"
