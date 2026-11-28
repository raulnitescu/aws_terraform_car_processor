##############################
# IAM Role for Lambda
##############################
resource "aws_iam_role" "lambda_execution" {
  name = "${var.project_name}-lambda-role-${var.environment}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })

  tags = { Service = "lambda" }
}

resource "aws_iam_policy_attachment" "lambda_sqs_access" {
  name       = "${var.project_name}-lambda-sqs-access-${var.environment}"
  roles      = [aws_iam_role.lambda_execution.name]
  policy_arn = "arn:aws:iam::aws:policy/AmazonSQSFullAccess"
}

resource "aws_iam_policy_attachment" "lambda_logging" {
  name       = "${var.project_name}-lambda-logging-${var.environment}"
  roles      = [aws_iam_role.lambda_execution.name]
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

data "archive_file" "vehicle_event_generator_package" {
  type        = "zip"
  source_file = "${path.module}/lambda/generate_vehicle_events.py"
  output_path = "${path.module}/lambda/generate_vehicle_events.zip"
}

data "archive_file" "vehicle_event_forwarder_package" {
  type        = "zip"
  source_file = "${path.module}/lambda/forward_vehicle_events.py"
  output_path = "${path.module}/lambda/forward_vehicle_events.zip"
}

resource "aws_lambda_function" "vehicle_event_generator" {
  function_name = "${var.project_name}-event-generator-${var.environment}"
  runtime       = "python3.9"
  role          = aws_iam_role.lambda_execution.arn
  handler       = "generate_vehicle_events.lambda_handler"

  filename         = data.archive_file.vehicle_event_generator_package.output_path
  source_code_hash = data.archive_file.vehicle_event_generator_package.output_base64sha256

  environment {
    variables = {
      QUEUE_URL = aws_sqs_queue.vehicle_events.url
    }
  }

  tags = { Service = "lambda" }
}

resource "aws_cloudwatch_event_rule" "vehicle_event_schedule" {
  name                = "${var.project_name}-event-schedule-${var.environment}"
  schedule_expression = "rate(1 minute)"

  tags = { Service = "cloudwatch" }
}

resource "aws_cloudwatch_event_target" "vehicle_event_generator" {
  rule      = aws_cloudwatch_event_rule.vehicle_event_schedule.name
  target_id = "vehicle-event-generator"
  arn       = aws_lambda_function.vehicle_event_generator.arn
}

resource "aws_lambda_permission" "allow_eventbridge_invoke_generator" {
  statement_id  = "AllowExecutionFromCloudWatch"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.vehicle_event_generator.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.vehicle_event_schedule.arn
}

resource "aws_lambda_function" "vehicle_event_forwarder" {
  function_name = "${var.project_name}-event-forwarder-${var.environment}"
  runtime       = "python3.9"
  role          = aws_iam_role.lambda_execution.arn
  handler       = "forward_vehicle_events.lambda_handler"

  filename         = data.archive_file.vehicle_event_forwarder_package.output_path
  source_code_hash = data.archive_file.vehicle_event_forwarder_package.output_base64sha256

  environment {
    variables = {
      INPUT_QUEUE_URL  = aws_sqs_queue.vehicle_events.url
      OUTPUT_QUEUE_URL = aws_sqs_queue.ingested_vehicle_events.url
    }
  }

  tags = { Service = "lambda" }
}

resource "aws_lambda_event_source_mapping" "vehicle_event_forwarder_source" {
  event_source_arn = aws_sqs_queue.vehicle_events.arn
  function_name    = aws_lambda_function.vehicle_event_forwarder.arn
  batch_size       = 10
  enabled          = true
}

moved {
  from = aws_iam_role.lambda_exec_role_916
  to   = aws_iam_role.lambda_execution
}

moved {
  from = aws_iam_policy_attachment.lambda_sqs_full_916
  to   = aws_iam_policy_attachment.lambda_sqs_access
}

moved {
  from = aws_iam_policy_attachment.lambda_basic_exec_916
  to   = aws_iam_policy_attachment.lambda_logging
}

moved {
  from = aws_lambda_function.vin_lambda_916
  to   = aws_lambda_function.vehicle_event_generator
}

moved {
  from = aws_cloudwatch_event_rule.every_minute_916
  to   = aws_cloudwatch_event_rule.vehicle_event_schedule
}

moved {
  from = aws_cloudwatch_event_target.lambda_trigger_916
  to   = aws_cloudwatch_event_target.vehicle_event_generator
}

moved {
  from = aws_lambda_permission.allow_events_916
  to   = aws_lambda_permission.allow_eventbridge_invoke_generator
}

moved {
  from = aws_lambda_function.cars_level_ingester_916
  to   = aws_lambda_function.vehicle_event_forwarder
}

moved {
  from = aws_lambda_event_source_mapping.produced_to_ingester_916
  to   = aws_lambda_event_source_mapping.vehicle_event_forwarder_source
}
