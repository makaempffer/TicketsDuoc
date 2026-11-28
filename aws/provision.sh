#!/bin/bash
set -e

REGION=${AWS_REGION:-us-east-1}
BACKEND_HOST=${BACKEND_HOST:-localhost}
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
LAB_ROLE_ARN="arn:aws:iam::${ACCOUNT_ID}:role/LabRole"

QUEUE_URL=$(aws sqs create-queue --queue-name ticketduoc-orders-queue --region "$REGION" --query QueueUrl --output text)
QUEUE_ARN=$(aws sqs get-queue-attributes --queue-url "$QUEUE_URL" --attribute-names QueueArn --region "$REGION" --query Attributes.QueueArn --output text)

python3 -c "import zipfile; z=zipfile.ZipFile('/tmp/lambda.zip','w'); z.write('${ROOT_DIR}/serverless/lambda_function.py','lambda_function.py'); z.close()"

if aws lambda get-function --function-name ticketduoc-order-processor --region "$REGION" >/dev/null 2>&1; then
  aws lambda update-function-code --function-name ticketduoc-order-processor --zip-file fileb:///tmp/lambda.zip --region "$REGION" >/dev/null
else
  aws lambda create-function \
    --function-name ticketduoc-order-processor \
    --runtime python3.12 \
    --role "$LAB_ROLE_ARN" \
    --handler lambda_function.lambda_handler \
    --zip-file fileb:///tmp/lambda.zip \
    --timeout 15 \
    --region "$REGION" >/dev/null
  aws lambda wait function-active-v2 --function-name ticketduoc-order-processor --region "$REGION"
fi

aws lambda wait function-updated --function-name ticketduoc-order-processor --region "$REGION" 2>/dev/null || true

MAPPING_UUID=$(aws lambda list-event-source-mappings --function-name ticketduoc-order-processor --event-source-arn "$QUEUE_ARN" --region "$REGION" --query "EventSourceMappings[0].UUID" --output text)
if [ "$MAPPING_UUID" = "None" ] || [ -z "$MAPPING_UUID" ]; then
  aws lambda create-event-source-mapping \
    --function-name ticketduoc-order-processor \
    --event-source-arn "$QUEUE_ARN" \
    --batch-size 1 \
    --region "$REGION" >/dev/null
fi

sed "s/BACKEND_HOST/${BACKEND_HOST}/g" "$SCRIPT_DIR/openapi.yaml" > /tmp/openapi-rendered.yaml

API_ID=$(aws apigateway get-rest-apis --region "$REGION" --query "items[?name=='ticketduoc-api'].id | [0]" --output text)
if [ "$API_ID" = "None" ] || [ -z "$API_ID" ]; then
  API_ID=$(aws apigateway import-rest-api --body fileb:///tmp/openapi-rendered.yaml --region "$REGION" --query id --output text)
else
  aws apigateway put-rest-api --rest-api-id "$API_ID" --mode overwrite --body fileb:///tmp/openapi-rendered.yaml --region "$REGION" >/dev/null
fi

aws apigateway create-deployment --rest-api-id "$API_ID" --stage-name prod --region "$REGION" >/dev/null

KEY_ID=$(aws apigateway get-api-keys --name-query ticketduoc-key --region "$REGION" --query "items[?name=='ticketduoc-key'].id | [0]" --output text)
if [ "$KEY_ID" = "None" ] || [ -z "$KEY_ID" ]; then
  KEY_ID=$(aws apigateway create-api-key --name ticketduoc-key --enabled --region "$REGION" --query id --output text)
fi
API_KEY_VALUE=$(aws apigateway get-api-key --api-key "$KEY_ID" --include-value --region "$REGION" --query value --output text)

PLAN_ID=$(aws apigateway get-usage-plans --region "$REGION" --query "items[?name=='ticketduoc-plan'].id | [0]" --output text)
if [ "$PLAN_ID" = "None" ] || [ -z "$PLAN_ID" ]; then
  PLAN_ID=$(aws apigateway create-usage-plan \
    --name ticketduoc-plan \
    --api-stages "apiId=${API_ID},stage=prod" \
    --throttle "burstLimit=50,rateLimit=100" \
    --region "$REGION" --query id --output text)
fi

EXISTING_KEY=$(aws apigateway get-usage-plan-keys --usage-plan-id "$PLAN_ID" --region "$REGION" --query "items[?id=='${KEY_ID}'].id | [0]" --output text)
if [ "$EXISTING_KEY" = "None" ] || [ -z "$EXISTING_KEY" ]; then
  aws apigateway create-usage-plan-key --usage-plan-id "$PLAN_ID" --key-id "$KEY_ID" --key-type API_KEY --region "$REGION" >/dev/null
fi

API_URL="https://${API_ID}.execute-api.${REGION}.amazonaws.com/prod"

if [ "$BACKEND_HOST" != "localhost" ]; then
  aws lambda update-function-configuration \
    --function-name ticketduoc-order-processor \
    --environment "Variables={BACKEND_URL=${API_URL},API_KEY=${API_KEY_VALUE}}" \
    --region "$REGION" >/dev/null
fi

echo "SQS_QUEUE_URL=${QUEUE_URL}"
echo "API_GATEWAY_URL=${API_URL}"
echo "API_KEY=${API_KEY_VALUE}"
