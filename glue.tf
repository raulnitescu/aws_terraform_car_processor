##############################
# IAM Role for Glue
##############################
resource "aws_iam_role" "glue_execution" {
  name = "${var.project_name}-glue-role-${var.environment}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "glue.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })

  tags = { Service = "glue" }
}

resource "aws_iam_policy_attachment" "glue_sqs_access" {
  name       = "${var.project_name}-glue-sqs-access-${var.environment}"
  roles      = [aws_iam_role.glue_execution.name]
  policy_arn = "arn:aws:iam::aws:policy/AmazonSQSFullAccess"
}

resource "aws_iam_policy_attachment" "glue_s3_access" {
  name       = "${var.project_name}-glue-s3-access-${var.environment}"
  roles      = [aws_iam_role.glue_execution.name]
  policy_arn = "arn:aws:iam::aws:policy/AmazonS3FullAccess"
}

resource "aws_iam_policy_attachment" "glue_logging" {
  name       = "${var.project_name}-glue-logging-${var.environment}"
  roles      = [aws_iam_role.glue_execution.name]
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchLogsFullAccess"
}

resource "aws_iam_policy_attachment" "glue_catalog_access" {
  name       = "${var.project_name}-glue-catalog-access-${var.environment}"
  roles      = [aws_iam_role.glue_execution.name]
  policy_arn = "arn:aws:iam::aws:policy/AWSGlueConsoleFullAccess"
}

resource "aws_glue_job" "vehicle_metrics_aggregation" {
  name     = "${var.project_name}-metrics-aggregation-${var.environment}"
  role_arn = aws_iam_role.glue_execution.arn

  command {
    name            = "glueetl"
    python_version  = "3"
    script_location = "s3://${aws_s3_bucket.glue_scripts.bucket}/glue/aggregate_vehicle_metrics.py"
  }

  default_arguments = {
    "--TempDir"          = "s3://${aws_s3_bucket.glue_scripts.bucket}/temp/"
    "--INPUT_QUEUE_URL"  = aws_sqs_queue.ingested_vehicle_events.url
    "--OUTPUT_QUEUE_URL" = aws_sqs_queue.vehicle_metrics.url
  }

  glue_version = "5.0"
  max_capacity = 2

  tags = { Service = "glue" }
}

resource "aws_glue_trigger" "vehicle_metrics_aggregation_schedule" {
  name     = "${var.project_name}-metrics-aggregation-schedule-${var.environment}"
  type     = "SCHEDULED"
  schedule = "cron(0/5 * * * ? *)"

  actions {
    job_name = aws_glue_job.vehicle_metrics_aggregation.name
  }

  tags = { Service = "glue" }
}

resource "aws_glue_job" "vehicle_metrics_iceberg_writer" {
  name     = "${var.project_name}-metrics-iceberg-writer-${var.environment}"
  role_arn = aws_iam_role.glue_execution.arn

  command {
    name            = "glueetl"
    python_version  = "3"
    script_location = "s3://${aws_s3_bucket.glue_scripts.bucket}/glue/write_vehicle_metrics_to_iceberg.py"
  }

  default_arguments = {
    "--TempDir"         = "s3://${aws_s3_bucket.glue_scripts.bucket}/temp/processed/"
    "--INPUT_QUEUE_URL" = aws_sqs_queue.vehicle_metrics.url
    "--ICEBERG_TABLE"   = "glue_catalog.default.test03"
  }

  glue_version = "5.0"
  max_capacity = 2

  tags = { Service = "glue" }
}

resource "aws_glue_trigger" "vehicle_metrics_iceberg_writer_schedule" {
  name     = "${var.project_name}-metrics-iceberg-writer-schedule-${var.environment}"
  type     = "SCHEDULED"
  schedule = "cron(3-59/5 * * * ? *)"

  actions {
    job_name = aws_glue_job.vehicle_metrics_iceberg_writer.name
  }

  tags = { Service = "glue" }
}

moved {
  from = aws_iam_role.glue_exec_role_916
  to   = aws_iam_role.glue_execution
}

moved {
  from = aws_iam_policy_attachment.glue_sqs_full_916
  to   = aws_iam_policy_attachment.glue_sqs_access
}

moved {
  from = aws_iam_policy_attachment.glue_s3_full_916
  to   = aws_iam_policy_attachment.glue_s3_access
}

moved {
  from = aws_iam_policy_attachment.glue_logs_full_916
  to   = aws_iam_policy_attachment.glue_logging
}

moved {
  from = aws_iam_policy_attachment.glue_catalog_full_916
  to   = aws_iam_policy_attachment.glue_catalog_access
}

moved {
  from = aws_glue_job.vin_metrics_job_916
  to   = aws_glue_job.vehicle_metrics_aggregation
}

moved {
  from = aws_glue_trigger.metrics_trigger_916
  to   = aws_glue_trigger.vehicle_metrics_aggregation_schedule
}

moved {
  from = aws_glue_job.vin_processed_job_916
  to   = aws_glue_job.vehicle_metrics_iceberg_writer
}

moved {
  from = aws_glue_trigger.processed_trigger_916
  to   = aws_glue_trigger.vehicle_metrics_iceberg_writer_schedule
}
