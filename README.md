ACN Internship Glue + Lambda Project - Terraform Setup



Overview

This Terraform project sets up:

\- S3 bucket for Glue scripts

\- Lambda functions (Producer + Consumer)

\- SQS queues

\- Glue jobs and triggers

\- IAM roles for Glue and Lambda



All resources are tagged automatically:

\- Name = ACN-INTERNSHIP

\- Owner = Nitescu Raul



How to Customize

1\. S3 Bucket:

&nbsp;  - File: s3.tf

&nbsp;  - Bucket name includes a timestamp for uniqueness. Change only if necessary.



2\. Glue Jobs:

&nbsp;  - File: glue.tf

&nbsp;  - To modify the Iceberg table, update TABLE\_NAME in Glue scripts:

&nbsp;    Example: TABLE\_NAME = "glue\_catalog.default.my\_custom\_table"



3\. Lambda Functions:

&nbsp;  - File: lambda.tf

&nbsp;  - Change queue URLs or function names via environment variables or the function\_name field.



4\. SQS Queues:

&nbsp;  - File: sqs.tf

&nbsp;  - Queue names can be updated if needed.



Apply Instructions

1\. Initialize Terraform:

&nbsp;  terraform init

2\. Preview changes:

&nbsp;  terraform plan

3\. Apply:

&nbsp;  terraform apply



Notes

\- AWS CLI must be configured for region eu-central-1

\- Glue IAM role includes AWSGlueConsoleFullAccess

\- S3 bucket names are unique via timestamp

\- All resources inherit tags automatically (Name = ACN-INTERNSHIP, Owner = Nitescu Raul)



