##############################
# IAM Role for Glue
##############################
resource "aws_iam_role" "glue_exec_role_916" {
  name = "${var.project}-glue-role-${var.env}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = { Service = "glue.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })

  tags = merge(local.common_tags, { Service = "glue" })
}

# Attach policies
resource "aws_iam_policy_attachment" "glue_sqs_full_916" {
  name       = "${var.project}-glue-sqs-full-${var.env}"
  roles      = [aws_iam_role.glue_exec_role_916.name]
  policy_arn = "arn:aws:iam::aws:policy/AmazonSQSFullAccess"
}

resource "aws_iam_policy_attachment" "glue_s3_full_916" {
  name       = "${var.project}-glue-s3-full-${var.env}"
  roles      = [aws_iam_role.glue_exec_role_916.name]
  policy_arn = "arn:aws:iam::aws:policy/AmazonS3FullAccess"
}

resource "aws_iam_policy_attachment" "glue_logs_full_916" {
  name       = "${var.project}-glue-logs-full-${var.env}"
  roles      = [aws_iam_role.glue_exec_role_916.name]
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchLogsFullAccess"
}

resource "aws_iam_policy_attachment" "glue_catalog_full_916" {
  name       = "${var.project}-glue-catalog-full-${var.env}"
  roles      = [aws_iam_role.glue_exec_role_916.name]
  policy_arn = "arn:aws:iam::aws:policy/AWSGlueConsoleFullAccess"
}

##############################
# Glue Job 1: vin_metrics_916.py
##############################
resource "aws_glue_job" "vin_metrics_job_916" {
  name     = "${var.project}-metrics-job-${var.env}"
  role_arn = aws_iam_role.glue_exec_role_916.arn

  command {
    name            = "glueetl"
    python_version  = "3"
    script_location = "s3://${aws_s3_bucket.glue_bucket_916.bucket}/glue/vin_metrics_916.py"
  }

  default_arguments = {
    "--TempDir"          = "s3://${aws_s3_bucket.glue_bucket_916.bucket}/temp/"
    "--INPUT_QUEUE_URL"  = aws_sqs_queue.vin_ingested_916.url
    "--OUTPUT_QUEUE_URL" = aws_sqs_queue.vin_processed_916.url
  }

  glue_version = "5.0"
  max_capacity = 2

  tags = merge(local.common_tags, { Service = "glue" })
}

resource "aws_glue_trigger" "metrics_trigger_916" {
  name     = "${var.project}-metrics-trigger-${var.env}"
  type     = "SCHEDULED"
  schedule = "cron(0/5 * * * ? *)"

  actions {
    job_name = aws_glue_job.vin_metrics_job_916.name
  }

  tags = merge(local.common_tags, { Service = "glue" })
}

##############################
# Glue Job 2: vin_processed_916.py
##############################
resource "aws_glue_job" "vin_processed_job_916" {
  name     = "${var.project}-processed-job-${var.env}"
  role_arn = aws_iam_role.glue_exec_role_916.arn

  command {
    name            = "glueetl"
    python_version  = "3"
    script_location = "s3://${aws_s3_bucket.glue_bucket_916.bucket}/glue/vin_processed_916.py"
  }

default_arguments = {
  "--TempDir"         = "s3://${aws_s3_bucket.glue_bucket_916.bucket}/temp/processed/"
  "--INPUT_QUEUE_URL" = aws_sqs_queue.vin_processed_916.url
  "--ICEBERG_TABLE"   = "glue_catalog.default.test03"  
}


  glue_version = "5.0"
  max_capacity = 2

  tags = merge(local.common_tags, { Service = "glue" })
}

resource "aws_glue_trigger" "processed_trigger_916" {
  name     = "${var.project}-processed-trigger-${var.env}"
  type     = "SCHEDULED"
  schedule = "cron(3-59/5 * * * ? *)"

  actions {
    job_name = aws_glue_job.vin_processed_job_916.name
  }

  tags = merge(local.common_tags, { Service = "glue" })
}
