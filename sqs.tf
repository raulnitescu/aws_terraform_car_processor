resource "aws_sqs_queue" "vin_produced_916" {
  name                       = "vin-produced-916"
  visibility_timeout_seconds = 60
  message_retention_seconds  = 90000
}

resource "aws_sqs_queue" "vin_ingested_916" {
  name                       = "vin-ingested-916"
  visibility_timeout_seconds = 60
  message_retention_seconds  = 90000
}

resource "aws_sqs_queue" "vin_processed_916" {
  name                       = "vin-processed-916"
  visibility_timeout_seconds = 60
  message_retention_seconds  = 90000
}

output "sqs_produced_url" {
  value = aws_sqs_queue.vin_produced_916.url
}
output "sqs_ingested_url" {
  value = aws_sqs_queue.vin_ingested_916.url
}
output "sqs_processed_url" {
  value = aws_sqs_queue.vin_processed_916.url
}
