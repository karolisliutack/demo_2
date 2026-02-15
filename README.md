# Serverless Health Check API

## Overview

A serverless health check API built on AWS that logs every incoming request to DynamoDB. The infrastructure is defined as code with Terraform and deployed automatically through a GitHub Actions CI/CD pipeline with separate staging and production environments.

## Architecture

- **AWS Lambda** (Python 3.12) running inside a private VPC
- **API Gateway** (REST API) with throttling and API key authentication
- **DynamoDB** with Server-Side Encryption using a Customer Managed KMS key
- **VPC** with private and public subnets and a NAT Gateway
- **CloudWatch Logs** for monitoring and audit trail
- **Terraform** for infrastructure as code
- **GitHub Actions** for CI/CD

```
Client --> API Gateway (API Key + Throttling) --> Lambda (VPC) --> DynamoDB (KMS Encrypted)
```

## Prerequisites

- AWS Account with appropriate IAM permissions
- Terraform >= 1.9.x
- AWS CLI configured
- GitHub repository with the following secrets:
  - `AWS_ACCESS_KEY_ID` - IAM access key for deployment
  - `AWS_SECRET_ACCESS_KEY` - IAM secret key for deployment
  - `AWS_REGION` - AWS region (us-east-2)
- S3 bucket `health-check-api-terraform-state` in us-east-1 for Terraform state
- DynamoDB table `terraform-state-lock` in us-east-1 for state locking

## Project Structure

```
.
├── .github/
│   └── workflows/
│       └── deploy.yml          # CI/CD pipeline
├── lambda/
│   ├── health_check.py         # Lambda function source code
│   └── requirements.txt        # Python dependencies
├── terraform/
│   ├── backend.tf              # S3 backend configuration
│   ├── main.tf                 # Root module - wires all modules together
│   ├── outputs.tf              # Root outputs (API URL, API key, etc.)
│   ├── providers.tf            # AWS provider configuration
│   ├── variables.tf            # Root input variables
│   ├── staging.tfvars          # Staging environment values
│   ├── prod.tfvars             # Production environment values
│   └── modules/
│       ├── api_gateway/        # API Gateway REST API, resources, methods, keys
│       ├── dynamodb/           # DynamoDB table with KMS encryption
│       ├── iam/                # IAM roles and policies for Lambda
│       ├── kms/                # Customer Managed KMS key
│       ├── lambda/             # Lambda function, packaging, VPC config
│       └── vpc/                # VPC, subnets, NAT Gateway, route tables
└── README.md
```

## CI/CD Pipeline

The GitHub Actions workflow handles deployment to both environments:

- **Push to main** -- Automatically deploys to staging:
  1. Security scan (checkov on Terraform code)
  2. Dependency scan (pip-audit on Lambda dependencies)
  3. Terraform plan and apply for staging

- **Manual trigger** -- Deploys to production:
  1. Security scan and dependency scan
  2. Terraform plan for prod
  3. Manual approval gate
  4. Terraform apply for prod

## Deploying

### Staging

Push to the main branch to trigger an automatic staging deployment:

```bash
git add .
git commit -m "Deploy to staging"
git push origin main
```

### Production

1. Go to GitHub Actions and select the Deploy workflow
2. Click "Run workflow"
3. Select the "prod" environment
4. Approve the deployment when prompted

## Testing the Endpoint

### GET Request

```bash
curl -H "x-api-key: YOUR_API_KEY" \
  https://<api-id>.execute-api.us-east-2.amazonaws.com/<env>/health
```

### POST Request

```bash
curl -X POST \
  -H "Content-Type: application/json" \
  -H "x-api-key: YOUR_API_KEY" \
  -d '{"payload": "test data"}' \
  https://<api-id>.execute-api.us-east-2.amazonaws.com/<env>/health
```

### POST without payload (returns 400)

```bash
curl -X POST \
  -H "Content-Type: application/json" \
  -H "x-api-key: YOUR_API_KEY" \
  -d '{"other": "data"}' \
  https://<api-id>.execute-api.us-east-2.amazonaws.com/<env>/health
```

## Design Choices

- **Modular Terraform**: Reusable modules for each AWS resource enable clean separation and potential reuse.
- **VPC for Lambda**: Provides network isolation as a security best practice.
- **KMS Customer Managed Key**: Gives full control over encryption keys with automatic rotation.
- **API Key Authentication**: Prevents unauthorized access to the health check endpoint.
- **REST API v1**: Chosen over HTTP API v2 to support native API key authentication and request validation.
- **Multi-environment via tfvars**: Simple, explicit configuration per environment without workspace complexity.
- **Single NAT Gateway**: Cost optimization for non-production; can be expanded to multi-AZ for production.
- **Least Privilege IAM**: All IAM policies scoped to specific resource ARNs, no wildcard permissions.

## Security Features

- IAM least privilege (no wildcards except AWS-mandated)
- DynamoDB SSE with Customer Managed KMS Key
- KMS key rotation enabled
- Lambda deployed in private VPC subnets
- API Gateway throttling (100 req/s, 50 burst)
- API key authentication required
- Input validation on POST requests
- IaC security scanning (checkov) in CI/CD
- Dependency scanning (pip-audit) in CI/CD
- CloudWatch logging for audit trail

## Initial Setup (One-time)

Create the S3 bucket and DynamoDB table used for Terraform remote state:

```bash
# Create S3 bucket for Terraform state
aws s3api create-bucket --bucket health-check-api-terraform-state --region us-east-1

# Enable versioning
aws s3api put-bucket-versioning --bucket health-check-api-terraform-state \
  --versioning-configuration Status=Enabled

# Create DynamoDB table for state locking
aws dynamodb create-table \
  --table-name terraform-state-lock \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST \
  --region us-east-1
```
