resource "aws_kms_key" "dynamodb" {
  description             = "${var.environment} DynamoDB encryption key"
  deletion_window_in_days = 10
  enable_key_rotation     = true

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "EnableRootAccountAccess"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${var.account_id}:root"
        }
        Action   = "kms:*"
        Resource = "*"
      }
    ]
  })

  tags = {
    Name = "${var.environment}-dynamodb-kms-key"
  }
}

resource "aws_kms_alias" "dynamodb" {
  name          = "alias/${var.environment}-dynamodb-key"
  target_key_id = aws_kms_key.dynamodb.key_id
}
