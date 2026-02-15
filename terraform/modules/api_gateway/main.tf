# ------------------------------------------------------------------------------
# REST API
# ------------------------------------------------------------------------------
resource "aws_api_gateway_rest_api" "health_check" {
  name        = "${var.environment}-health-check-api"
  description = "Health Check API for ${var.environment}"

  endpoint_configuration {
    types = ["REGIONAL"]
  }

  tags = {
    Name = "${var.environment}-health-check-api"
  }
}

# ------------------------------------------------------------------------------
# Request Validator
# ------------------------------------------------------------------------------
resource "aws_api_gateway_request_validator" "health_check" {
  name                        = "${var.environment}-request-validator"
  rest_api_id                 = aws_api_gateway_rest_api.health_check.id
  validate_request_body       = true
  validate_request_parameters = true
}

# ------------------------------------------------------------------------------
# /health Resource
# ------------------------------------------------------------------------------
resource "aws_api_gateway_resource" "health" {
  rest_api_id = aws_api_gateway_rest_api.health_check.id
  parent_id   = aws_api_gateway_rest_api.health_check.root_resource_id
  path_part   = "health"
}

# ------------------------------------------------------------------------------
# GET Method
# ------------------------------------------------------------------------------
resource "aws_api_gateway_method" "get" {
  rest_api_id          = aws_api_gateway_rest_api.health_check.id
  resource_id          = aws_api_gateway_resource.health.id
  http_method          = "GET"
  authorization        = "NONE"
  api_key_required     = true
  request_validator_id = aws_api_gateway_request_validator.health_check.id
}

resource "aws_api_gateway_integration" "get" {
  rest_api_id             = aws_api_gateway_rest_api.health_check.id
  resource_id             = aws_api_gateway_resource.health.id
  http_method             = aws_api_gateway_method.get.http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = var.lambda_invoke_arn
}

# ------------------------------------------------------------------------------
# POST Method
# ------------------------------------------------------------------------------
resource "aws_api_gateway_method" "post" {
  rest_api_id          = aws_api_gateway_rest_api.health_check.id
  resource_id          = aws_api_gateway_resource.health.id
  http_method          = "POST"
  authorization        = "NONE"
  api_key_required     = true
  request_validator_id = aws_api_gateway_request_validator.health_check.id
}

resource "aws_api_gateway_integration" "post" {
  rest_api_id             = aws_api_gateway_rest_api.health_check.id
  resource_id             = aws_api_gateway_resource.health.id
  http_method             = aws_api_gateway_method.post.http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = var.lambda_invoke_arn
}

# ------------------------------------------------------------------------------
# Deployment & Stage
# ------------------------------------------------------------------------------
resource "aws_api_gateway_deployment" "health_check" {
  rest_api_id = aws_api_gateway_rest_api.health_check.id

  triggers = {
    redeployment = sha1(jsonencode([
      aws_api_gateway_resource.health.id,
      aws_api_gateway_method.get.id,
      aws_api_gateway_method.post.id,
      aws_api_gateway_integration.get.id,
      aws_api_gateway_integration.post.id,
    ]))
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_api_gateway_stage" "health_check" {
  deployment_id = aws_api_gateway_deployment.health_check.id
  rest_api_id   = aws_api_gateway_rest_api.health_check.id
  stage_name    = var.environment

  tags = {
    Name = "${var.environment}-health-check-stage"
  }
}

# ------------------------------------------------------------------------------
# Throttling via Method Settings
# ------------------------------------------------------------------------------
resource "aws_api_gateway_method_settings" "health_check" {
  rest_api_id = aws_api_gateway_rest_api.health_check.id
  stage_name  = aws_api_gateway_stage.health_check.stage_name
  method_path = "*/*"

  settings {
    throttling_rate_limit  = 100
    throttling_burst_limit = 50
  }
}

# ------------------------------------------------------------------------------
# API Key & Usage Plan
# ------------------------------------------------------------------------------
resource "aws_api_gateway_api_key" "health_check" {
  name    = "${var.environment}-health-check-api-key"
  enabled = true

  tags = {
    Name = "${var.environment}-health-check-api-key"
  }
}

resource "aws_api_gateway_usage_plan" "health_check" {
  name = "${var.environment}-health-check-usage-plan"

  api_stages {
    api_id = aws_api_gateway_rest_api.health_check.id
    stage  = aws_api_gateway_stage.health_check.stage_name
  }

  throttle_settings {
    rate_limit  = 100
    burst_limit = 50
  }

  tags = {
    Name = "${var.environment}-health-check-usage-plan"
  }
}

resource "aws_api_gateway_usage_plan_key" "health_check" {
  key_id        = aws_api_gateway_api_key.health_check.id
  key_type      = "API_KEY"
  usage_plan_id = aws_api_gateway_usage_plan.health_check.id
}

# ------------------------------------------------------------------------------
# Lambda Permission for API Gateway
# ------------------------------------------------------------------------------
resource "aws_lambda_permission" "api_gateway" {
  statement_id  = "AllowAPIGatewayInvoke"
  action        = "lambda:InvokeFunction"
  function_name = var.lambda_function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.health_check.execution_arn}/*/*"
}
