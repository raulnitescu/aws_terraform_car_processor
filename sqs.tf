resource "aws_sqs_queue" "vehicle_events" {
  name                       = "${var.project_name}-vehicle-events-${var.environment}"
  visibility_timeout_seconds = 60
  message_retention_seconds  = 90000
}

resource "aws_sqs_queue" "ingested_vehicle_events" {
  name                       = "${var.project_name}-ingested-vehicle-events-${var.environment}"
  visibility_timeout_seconds = 60
  message_retention_seconds  = 90000
}

resource "aws_sqs_queue" "vehicle_metrics" {
  name                       = "${var.project_name}-vehicle-metrics-${var.environment}"
  visibility_timeout_seconds = 60
  message_retention_seconds  = 90000
}

output "vehicle_events_queue_url" {
  description = "URL of the queue receiving generated vehicle events"
  value       = aws_sqs_queue.vehicle_events.url
}

output "ingested_vehicle_events_queue_url" {
  description = "URL of the queue receiving ingested vehicle events"
  value       = aws_sqs_queue.ingested_vehicle_events.url
}

output "vehicle_metrics_queue_url" {
  description = "URL of the queue receiving aggregated vehicle metrics"
  value       = aws_sqs_queue.vehicle_metrics.url
}

moved {
  from = aws_sqs_queue.vin_produced_916
  to   = aws_sqs_queue.vehicle_events
}

moved {
  from = aws_sqs_queue.vin_ingested_916
  to   = aws_sqs_queue.ingested_vehicle_events
}

moved {
  from = aws_sqs_queue.vin_processed_916
  to   = aws_sqs_queue.vehicle_metrics
}
