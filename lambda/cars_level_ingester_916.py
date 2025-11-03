import json
import boto3
import os

# Use environment variable for output queue
OUTPUT_QUEUE_URL = os.environ["OUTPUT_QUEUE_URL"]

sqs_client = boto3.client("sqs", region_name=os.environ.get("AWS_REGION", "eu-central-1"))

def lambda_handler(event, context):
    for record in event['Records']:
        body = record['body']
        sqs_client.send_message(
            QueueUrl=OUTPUT_QUEUE_URL,
            MessageBody=body
        )

    print(f"Trimise {len(event['Records'])} mesaje în {OUTPUT_QUEUE_URL}")
    return {
        "statusCode": 200,
        "body": f"{len(event['Records'])} messages processed"
    }
