import sys
import json
import boto3
from datetime import datetime
from pyspark.sql import SparkSession, Row
from pyspark.sql.types import StructType, StructField, StringType, MapType, IntegerType, TimestampType
from pyspark import SparkConf, SparkContext
from awsglue.utils import getResolvedOptions

# --- CONFIG from Glue job parameters ---
args = getResolvedOptions(sys.argv, ['INPUT_QUEUE_URL', 'ICEBERG_TABLE'])
INPUT_QUEUE_URL = args['INPUT_QUEUE_URL']
TABLE_NAME = args['ICEBERG_TABLE']

# -----------------------------
# Spark + Iceberg config
# -----------------------------
conf = SparkConf() \
    .setAppName("VinMetricsGlueJob_916") \
    .set("spark.sql.extensions", "org.apache.iceberg.spark.extensions.IcebergSparkSessionExtensions") \
    .set("spark.sql.catalog.glue_catalog", "org.apache.iceberg.spark.SparkCatalog") \
    .set("spark.sql.catalog.glue_catalog.warehouse", "s3://vin-data-iceberg-table-raul/") \
    .set("spark.sql.catalog.glue_catalog.catalog-impl", "org.apache.iceberg.aws.glue.GlueCatalog") \
    .set("spark.sql.catalog.glue_catalog.io-impl", "org.apache.iceberg.aws.s3.S3FileIO")
sc = SparkContext(conf=conf)
spark = SparkSession(sc)

# -----------------------------
# Helper: convert milliseconds -> timestamp
# -----------------------------
def ms_to_ts(ms):
    return datetime.fromtimestamp(ms / 1000.0) if ms is not None else datetime(1970,1,1)

# -----------------------------
# SQS config
# -----------------------------
sqs_client = boto3.client('sqs', region_name='eu-central-1')

# -----------------------------
# Read ALL messages from SQS
# -----------------------------
all_messages = []
while True:
    response = sqs_client.receive_message(
        QueueUrl=INPUT_QUEUE_URL,
        MaxNumberOfMessages=10,
        WaitTimeSeconds=2
    )
    messages = response.get("Messages", [])
    if not messages:
        break
    all_messages.extend(messages)

rows = []
for msg in all_messages:
    body = json.loads(msg['Body'])
    for vin, windows in body.items():
        for window_name, info in windows.items():
            start_ts = ms_to_ts(info.get("start_time"))
            end_ts = ms_to_ts(info.get("end_time"))
            metric_map = info.get("metrics", {}) or {}
            sorted_metric_map = {k: metric_map[k] for k in sorted(metric_map.keys(), key=lambda x: int(x.replace("level", "")))}
            if window_name == "last_5min":
                bin_val = 5
            elif window_name == "last_1h":
                bin_val = 60
            elif window_name == "last_1d":
                bin_val = 1440
            else:
                bin_val = 0
            tags_ts = {
                "start_time": start_ts,
                "end_time": end_ts
            }
            rows.append(Row(
                vin=vin or "",
                timestamp=start_ts,
                metric_value=sorted_metric_map,
                bin=bin_val,
                tags=tags_ts
            ))

# -----------------------------
# Spark DataFrame Schema
# -----------------------------
schema = StructType([
    StructField("vin", StringType(), True),
    StructField("timestamp", TimestampType(), True),
    StructField("metric_value", MapType(StringType(), IntegerType()), True),
    StructField("bin", IntegerType(), True),
    StructField("tags", MapType(StringType(), TimestampType()), True)
])

df = spark.createDataFrame(rows, schema=schema)

# -----------------------------
# Write directly to existing Iceberg table
# -----------------------------
df.writeTo(TABLE_NAME).append()

# -----------------------------
# Delete processed messages from SQS
# -----------------------------
for msg in all_messages:
    sqs_client.delete_message(
        QueueUrl=INPUT_QUEUE_URL,
        ReceiptHandle=msg['ReceiptHandle']
    )

print(f"Glue Job _916 finished. {len(all_messages)} messages processed and appended to Iceberg table {TABLE_NAME}.")
