##############################
# IAM Role for Lambda
##############################
resource "aws_iam_role" "lambda_exec_role_916" {
  name = "${var.project}-lambda-role-${var.env}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })

  tags = merge(local.common_tags, { Service = "lambda" })
}

# Attach policies
resource "aws_iam_policy_attachment" "lambda_sqs_full_916" {
  name       = "${var.project}-lambda-sqs-full-${var.env}"
  roles      = [aws_iam_role.lambda_exec_role_916.name]
  policy_arn = "arn:aws:iam::aws:policy/AmazonSQSFullAccess"
}

resource "aws_iam_policy_attachment" "lambda_basic_exec_916" {
  name       = "${var.project}-lambda-basic-exec-${var.env}"
  roles      = [aws_iam_role.lambda_exec_role_916.name]
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

##############################
# ZIP for Lambdas
##############################
data "archive_file" "vin_lambda_zip_916" {
  type        = "zip"
  source_file = "${path.module}/lambda/vin_producer_916.py"
  output_path = "${path.module}/lambda/vin_producer_916.zip"
}

data "archive_file" "cars_level_ingester_zip_916" {
  type        = "zip"
  source_file = "${path.module}/lambda/cars_level_ingester_916.py"
  output_path = "${path.module}/lambda/cars_level_ingester_916.zip"
}

##############################
# Lambda Producer
##############################
resource "aws_lambda_function" "vin_lambda_916" {
  function_name = "${var.project}-generator-lambda-${var.env}"
  runtime       = "python3.9"
  role          = aws_iam_role.lambda_exec_role_916.arn
  handler       = "vin_producer_916.lambda_handler"

  filename         = data.archive_file.vin_lambda_zip_916.output_path
  source_code_hash = data.archive_file.vin_lambda_zip_916.output_base64sha256

  environment {
    variables = {
      QUEUE_URL = aws_sqs_queue.vin_produced_916.url
    }
  }

  tags = merge(local.common_tags, { Service = "lambda" })
}

##############################
# CloudWatch Event Trigger
##############################
resource "aws_cloudwatch_event_rule" "every_minute_916" {
  name                = "every-minute-${var.env}"
  schedule_expression = "rate(1 minute)"

  tags = merge(local.common_tags, { Service = "cloudwatch" })
}

resource "aws_cloudwatch_event_target" "lambda_trigger_916" {
  rule      = aws_cloudwatch_event_rule.every_minute_916.name
  target_id = "vin-lambda"
  arn       = aws_lambda_function.vin_lambda_916.arn
}

resource "aws_lambda_permission" "allow_events_916" {
  statement_id  = "AllowExecutionFromCloudWatch"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.vin_lambda_916.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.every_minute_916.arn
}

##############################
# Lambda Consumer
##############################
resource "aws_lambda_function" "cars_level_ingester_916" {
  function_name = "${var.project}-level-ingester-${var.env}"
  runtime       = "python3.9"
  role          = aws_iam_role.lambda_exec_role_916.arn
  handler       = "cars_level_ingester_916.lambda_handler"

  filename         = data.archive_file.cars_level_ingester_zip_916.output_path
  source_code_hash = data.archive_file.cars_level_ingester_zip_916.output_base64sha256

  environment {
    variables = {
      INPUT_QUEUE_URL  = aws_sqs_queue.vin_produced_916.url
      OUTPUT_QUEUE_URL = aws_sqs_queue.vin_ingested_916.url
    }
  }

  tags = merge(local.common_tags, { Service = "lambda" })
}

resource "aws_lambda_event_source_mapping" "produced_to_ingester_916" {
  event_source_arn  = aws_sqs_queue.vin_produced_916.arn
  function_name     = aws_lambda_function.cars_level_ingester_916.arn
  batch_size        = 10
  enabled           = true
}
