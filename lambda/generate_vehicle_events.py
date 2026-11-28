import time
import random
import json
import boto3
import os

QUEUE_URL = os.environ["QUEUE_URL"]

VEHICLE_IDENTIFIERS = [
    "WBAH9F2L5XK2A01", "WBAM8G7Q3NJ4B02", "WBAP2T1V8QK3C03", "WBAJ5K6R4LM5F04",
    "WBAN3P8H9XJ7E05", "WBAF2L7Q5NK9D06", "WBAK8M1T4VJ1G07", "WBAP9Q3L2MK2H08",
    "WBAH4R7N6XJ4J09", "WBAM2T5K8VK6R10", "WBAJ7P9L1NJ8P11", "WBAN5K3H4XK0L12",
    "WBAF1M8Q7VJ2X13", "WBAK3L6R2NJ4O14", "WBAP7T4K9XK6K15", "WBAH2Q5L3VK8Z16",
    "WBAM4R8N6XJ0Y17", "WBAJ6T1K5NJ2U18", "WBAN9L7Q2XK4Q19", "WBAF3P8R4VJ6H20"
]

VEHICLE_BRANDS = ["BMW", "AUDI", "MERCEDES", "TOYOTA", "HONDA"]
VEHICLE_COLOURS = ["BLACK SAPPHIRE METALLIC", "WHITE PEARL", "SILVER METALLIC", "RED CRYSTAL", "BLUE OCEAN"]

sqs_client = boto3.client("sqs", region_name=os.environ.get("AWS_REGION", "eu-central-1"))

def lambda_handler(event=None, context=None):
    event_timestamp_ms = int(time.time() * 1000)
    for vehicle_id in VEHICLE_IDENTIFIERS:
        vehicle_event = {
            "vin": vehicle_id,
            "brand": random.choice(VEHICLE_BRANDS),
            "colourCode": random.choice(VEHICLE_COLOURS),
            "timestamp": event_timestamp_ms,
            "connection_level": random.randint(0, 10),
        }
        sqs_client.send_message(
            QueueUrl=QUEUE_URL,
            MessageBody=json.dumps(vehicle_event),
        )

    print(f"Sent {len(VEHICLE_IDENTIFIERS)} vehicle events at {time.strftime('%Y-%m-%d %H:%M:%S', time.gmtime())}")
    return {
        "statusCode": 200,
        "body": f"Sent {len(VEHICLE_IDENTIFIERS)} vehicle events to the SQS queue {QUEUE_URL}",
    }
