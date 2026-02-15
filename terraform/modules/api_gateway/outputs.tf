output "api_endpoint" {
  description = "API Gateway invoke URL"
  value       = "${aws_api_gateway_stage.health_check.invoke_url}/health"
}

output "api_key_value" {
  description = "API key value for authentication"
  value       = aws_api_gateway_api_key.health_check.value
  sensitive   = true
}

output "rest_api_id" {
  description = "ID of the REST API"
  value       = aws_api_gateway_rest_api.health_check.id
}

output "stage_name" {
  description = "Name of the deployed stage"
  value       = aws_api_gateway_stage.health_check.stage_name
}
