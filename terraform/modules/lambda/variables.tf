variable "environment" {
  description = "Deployment environment"
  type        = string
}

variable "lambda_role_arn" {
  description = "ARN of the Lambda execution role"
  type        = string
}

variable "filename" {
  description = "Path to the Lambda deployment package"
  type        = string
}

variable "dynamodb_table_name" {
  description = "Name of the DynamoDB table"
  type        = string
}

variable "subnet_ids" {
  description = "List of private subnet IDs for VPC config"
  type        = list(string)
}

variable "security_group_id" {
  description = "Security group ID for Lambda VPC config"
  type        = string
}
