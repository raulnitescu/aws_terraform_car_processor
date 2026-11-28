data "aws_caller_identity" "current" {}

resource "aws_s3_bucket" "glue_scripts" {
  bucket        = "${var.project_name}-glue-${var.environment}-${data.aws_caller_identity.current.account_id}-${var.region}"
  force_destroy = true
}

resource "aws_s3_object" "vehicle_metrics_aggregation_script" {
  bucket = aws_s3_bucket.glue_scripts.id
  key    = "glue/aggregate_vehicle_metrics.py"
  source = "${path.module}/glue/aggregate_vehicle_metrics.py"
}

resource "aws_s3_object" "iceberg_writer_script" {
  bucket = aws_s3_bucket.glue_scripts.id
  key    = "glue/write_vehicle_metrics_to_iceberg.py"
  source = "${path.module}/glue/write_vehicle_metrics_to_iceberg.py"
}

moved {
  from = aws_s3_bucket.glue_bucket_916
  to   = aws_s3_bucket.glue_scripts
}

moved {
  from = aws_s3_object.glue_script_metrics_916
  to   = aws_s3_object.vehicle_metrics_aggregation_script
}

moved {
  from = aws_s3_object.glue_script_processed_916
  to   = aws_s3_object.iceberg_writer_script
}
