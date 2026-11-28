import json
import os
import urllib.request


def lambda_handler(event, context):
    backend_url = os.environ.get("BACKEND_URL", "").rstrip("/")
    api_key = os.environ.get("API_KEY", "")
    processed = []

    for record in event.get("Records", []):
        body = json.loads(record["body"])
        order_id = body.get("orderId")
        ticket_id = body.get("ticketId")

        if backend_url and ticket_id and order_id:
            for path in [f"/tickets/{ticket_id}/sell", f"/orders/{order_id}/confirm"]:
                req = urllib.request.Request(f"{backend_url}{path}", method="PUT")
                if api_key:
                    req.add_header("x-api-key", api_key)
                with urllib.request.urlopen(req, timeout=5) as resp:
                    print(f"PUT {path} -> {resp.status}")

        print(f"Processed order {order_id} for ticket {ticket_id}")
        processed.append(order_id)

    return {
        "statusCode": 200,
        "body": json.dumps({"processedOrders": processed})
    }
