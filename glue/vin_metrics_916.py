import sys
import json
import time
from datetime import datetime, timedelta
import boto3
from pyspark.sql import SparkSession, functions as F
from pyspark.sql.types import StructType, StructField, StringType, LongType, IntegerType
from awsglue.utils import getResolvedOptions

# --- CONFIG from Glue job parameters ---
args = getResolvedOptions(sys.argv, ['INPUT_QUEUE_URL', 'OUTPUT_QUEUE_URL'])
INPUT_QUEUE_URL = args['INPUT_QUEUE_URL']
OUTPUT_QUEUE_URL = args['OUTPUT_QUEUE_URL']

# --- SPARK SESSION ---
spark = SparkSession.builder.appName("VINMetricsGlueJob_916").getOrCreate()

# --- SCHEMA ---
schema = StructType([
    StructField("vin", StringType(), True),
    StructField("brand", StringType(), True),
    StructField("colourCode", StringType(), True),
    StructField("timestamp", LongType(), True),
    StructField("connection_level", IntegerType(), True)
])

# --- CLIENT SQS ---
sqs_client = boto3.client("sqs", region_name='eu-central-1')

# --- HELPER FUNCTIONS ---
def receive_messages(queue_url, max_messages=10):
    response = sqs_client.receive_message(
        QueueUrl=queue_url,
        MaxNumberOfMessages=max_messages,
        WaitTimeSeconds=2
    )
    return response.get("Messages", [])

def load_all_messages():
    all_vins = []
    while True:
        messages = receive_messages(INPUT_QUEUE_URL, max_messages=10)
        if not messages:
            break
        for msg in messages:
            try:
                body = json.loads(msg["Body"])
                if isinstance(body, dict) and "vin" in body:
                    all_vins.append(body)
            except Exception as e:
                print(f"Error passing message: {e}")
    if not all_vins:
        print("There are no new messages in SQS")
        return None
    return spark.createDataFrame(all_vins, schema)

def send_sqs_message(results):
    if not results:
        print("There is no data to be send")
        return
    sorted_results = dict(sorted(results.items(), key=lambda item: item[0][-2:]))
    sqs_client.send_message(
        QueueUrl=OUTPUT_QUEUE_URL,
        MessageBody=json.dumps(sorted_results, indent=2)
    )
    print(f"Message sent in SQS with {len(sorted_results)} VINs")

def align_time(now, window_name):
    if window_name == "last_5min":
        minute = (now.minute // 5) * 5
        aligned = now.replace(minute=minute, second=0, microsecond=0)
    elif window_name == "last_1h":
        aligned = now.replace(minute=0, second=0, microsecond=0)
    elif window_name == "last_1d":
        aligned = now.replace(hour=0, minute=0, second=0, microsecond=0)
    else:
        aligned = now
    return int(aligned.timestamp() * 1000)

def run_window_job(df, now_ms, window_name, window_ms):
    now = datetime.utcfromtimestamp(now_ms / 1000.0)
    aligned_end = align_time(now, window_name)
    start_ms = aligned_end - window_ms
    df_window = df.filter((F.col("timestamp") >= start_ms) & (F.col("timestamp") <= aligned_end))
    if df_window.count() == 0:
        return {}
    df_counts = df_window.groupBy("vin", "connection_level").count().collect()
    results = {}
    for row in df_counts:
        vin = row["vin"]
        level = row["connection_level"]
        count = row["count"]
        if vin not in results:
            metrics_dict = {f"level{i}": 0 for i in range(11)}
            results[vin] = {
                window_name: {
                    "start_time": start_ms,
                    "end_time": aligned_end,
                    "metrics": metrics_dict,
                    "window": window_name
                }
            }
        results[vin][window_name]["metrics"][f"level{level}"] = count
    return results

# --- MAIN ---
if __name__ == "__main__":
    df = load_all_messages()
    if df is None:
        print("There is no data in SQS, we are not sending anything")
    else:
        now = datetime.utcnow()
        now_ms = int(now.timestamp() * 1000)
        results_5min = run_window_job(df, now_ms, "last_5min", 5*60*1000)
        send_sqs_message(results_5min)
        if now.minute in [0,1,2,3]:
            results_1h = run_window_job(df, now_ms, "last_1h", 60*60*1000)
            send_sqs_message(results_1h)
        if now.hour == 10 and now.minute in [0,1,2,3]:
            results_1d = run_window_job(df, now_ms, "last_1d", 24*60*60*1000)
            send_sqs_message(results_1d)
