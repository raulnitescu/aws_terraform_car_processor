# -----------------------------
# S3 Bucket for Glue Python scripts
# -----------------------------
resource "aws_s3_bucket" "glue_bucket_916" {
  # The bucket name includes a timestamp to make it unique on each apply
  bucket        = "vin-glue-scripts-916-${formatdate("YYYYMMDDHHmmss", timestamp())}"
  force_destroy = true
}

# -----------------------------
# Upload vin_metrics_916.py to the bucket
# -----------------------------
resource "aws_s3_object" "glue_script_metrics_916" {
  bucket = aws_s3_bucket.glue_bucket_916.id
  key    = "glue/vin_metrics_916.py"
  source = "${path.module}/glue/vin_metrics_916.py"
}

# -----------------------------
# Upload vin_processed_916.py to the bucket
# -----------------------------
resource "aws_s3_object" "glue_script_processed_916" {
  bucket = aws_s3_bucket.glue_bucket_916.id
  key    = "glue/vin_processed_916.py"
  source = "${path.module}/glue/vin_processed_916.py"
}
