import json
import uuid
import os
import logging
from datetime import datetime, timezone

import boto3

logger = logging.getLogger()
logger.setLevel(logging.INFO)

dynamodb = boto3.resource("dynamodb")
TABLE_NAME = os.environ.get("DYNAMODB_TABLE", "requests-db")
ENVIRONMENT = os.environ.get("ENVIRONMENT", "unknown")


def handler(event, context):
    """Health check endpoint handler."""
    logger.info("Received event: %s", json.dumps(event))

    try:
        http_method = event.get("httpMethod", "UNKNOWN")
        path = event.get("path", "/health")
        source_ip = (
            event.get("requestContext", {})
            .get("identity", {})
            .get("sourceIp", "unknown")
        )

        # Input validation for POST requests
        body = {}
        if http_method == "POST":
            try:
                body = json.loads(event.get("body", "{}") or "{}")
            except json.JSONDecodeError:
                return {
                    "statusCode": 400,
                    "headers": {"Content-Type": "application/json"},
                    "body": json.dumps(
                        {
                            "status": "error",
                            "message": "Invalid JSON in request body.",
                        }
                    ),
                }

            if "payload" not in body:
                return {
                    "statusCode": 400,
                    "headers": {"Content-Type": "application/json"},
                    "body": json.dumps(
                        {
                            "status": "error",
                            "message": "Missing required field: payload",
                        }
                    ),
                }

        # Generate unique request ID
        request_id = str(uuid.uuid4())
        timestamp = datetime.now(timezone.utc).isoformat()

        # Save to DynamoDB
        table = dynamodb.Table(TABLE_NAME)
        item = {
            "id": request_id,
            "timestamp": timestamp,
            "method": http_method,
            "path": path,
            "source_ip": source_ip,
            "environment": ENVIRONMENT,
        }

        if body.get("payload"):
            item["payload"] = str(body["payload"])

        table.put_item(Item=item)
        logger.info("Saved request %s to DynamoDB", request_id)

        return {
            "statusCode": 200,
            "headers": {"Content-Type": "application/json"},
            "body": json.dumps(
                {
                    "status": "healthy",
                    "message": "Request processed and saved.",
                    "request_id": request_id,
                }
            ),
        }

    except Exception as e:
        logger.error("Error processing request: %s", str(e))
        return {
            "statusCode": 500,
            "headers": {"Content-Type": "application/json"},
            "body": json.dumps(
                {"status": "error", "message": "Internal server error."}
            ),
        }
