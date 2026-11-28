# Vehicle Data Pipeline

Terraform provisions an AWS vehicle-event pipeline with scheduled event generation, SQS queues, Lambda functions, and AWS Glue jobs. The metrics writer stores aggregated results in an existing Apache Iceberg table.

## Architecture

1. EventBridge invokes the vehicle-event generator Lambda every minute.
2. The generator publishes vehicle events to the `vehicle_events` SQS queue.
3. The forwarding Lambda moves events to the ingestion queue.
4. The metrics aggregation Glue job calculates five-minute, hourly, and daily connection-level metrics.
5. The Iceberg writer Glue job appends those metrics to the configured catalog table.

Glue scripts are uploaded to an S3 bucket named with the project, AWS account ID, and region. This keeps the bucket name globally unique and stable across Terraform runs.

## Configuration

Set variables through a `terraform.tfvars` file or the usual `-var` arguments:

| Variable | Default | Description |
| --- | --- | --- |
| `project_name` | `vehicle-data-pipeline` | Prefix used for resource names |
| `environment` | `dev` | Deployment environment |
| `region` | `eu-central-1` | AWS region |

The Glue writer targets `glue_catalog.default.test03`; change `--ICEBERG_TABLE` in `glue.tf` to use another existing table. The Iceberg warehouse location is configured in `glue/write_vehicle_metrics_to_iceberg.py`.

## Deploy

Configure AWS credentials and initialize Terraform:

```shell
terraform init
terraform plan
terraform apply
```

The plan renames several AWS resources to remove the previous numeric suffix and replaces AWS resources whose physical names cannot be updated in place. Review the plan before applying, especially if existing queues contain messages or the S3 bucket contains data. Terraform `moved` blocks preserve the state association for renamed Terraform resources.
