resource "aws_cloudwatch_log_group" "lambda" {
  name              = "/aws/lambda/${var.environment}-health-check-function"
  retention_in_days = 14

  tags = {
    Name = "${var.environment}-health-check-log-group"
  }
}

resource "aws_lambda_function" "health_check" {
  function_name = "${var.environment}-health-check-function"
  role          = var.lambda_role_arn
  handler       = "health_check.handler"
  runtime       = "python3.12"
  timeout       = 30
  memory_size   = 128

  filename         = var.filename
  source_code_hash = filebase64sha256(var.filename)

  vpc_config {
    subnet_ids         = var.subnet_ids
    security_group_ids = [var.security_group_id]
  }

  environment {
    variables = {
      DYNAMODB_TABLE = var.dynamodb_table_name
      ENVIRONMENT    = var.environment
    }
  }

  depends_on = [aws_cloudwatch_log_group.lambda]

  tags = {
    Name = "${var.environment}-health-check-function"
  }
}
