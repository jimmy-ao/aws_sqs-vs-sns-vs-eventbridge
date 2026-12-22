"""Pizza-as-a-Service kitchen.

Reads orders from SQS, cooks the reasonable ones, and refuses pineapple
(unless PINEAPPLE_TOLERANCE is "true"). Refused orders are reported as
batch item failures, so SQS retries them and, after maxReceiveCount
attempts, moves them to the dead-letter queue.
"""

import json
import logging
import os

logger = logging.getLogger()
logger.setLevel(logging.INFO)

PINEAPPLE_TOLERANCE = os.environ.get("PINEAPPLE_TOLERANCE", "false").lower() == "true"


class PineappleError(Exception):
    """Raised when someone orders pineapple on a pizza."""


def cook(order: dict) -> None:
    toppings = [t.lower() for t in order.get("toppings", [])]
    if "pineapple" in toppings and not PINEAPPLE_TOLERANCE:
        raise PineappleError(f"order {order.get('orderId')} has pineapple. The chef refuses.")
    logger.info("Cooked order %s: %s", order.get("orderId"), ", ".join(toppings) or "plain")


def handler(event, context):
    failures = []

    for record in event.get("Records", []):
        message_id = record["messageId"]
        receive_count = record.get("attributes", {}).get("ApproximateReceiveCount", "?")
        try:
            order = json.loads(record["body"])
            cook(order)
        except PineappleError as err:
            logger.warning("Attempt %s: %s", receive_count, err)
            failures.append({"itemIdentifier": message_id})
        except (json.JSONDecodeError, KeyError) as err:
            logger.error("Unreadable order %s: %s", message_id, err)
            failures.append({"itemIdentifier": message_id})

    return {"batchItemFailures": failures}
