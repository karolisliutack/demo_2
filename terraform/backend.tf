terraform {
  backend "s3" {
    bucket         = "health-check-api-terraform-state"
    dynamodb_table = "terraform-state-lock"
    region         = "us-east-1"
    encrypt        = true
  }
}
