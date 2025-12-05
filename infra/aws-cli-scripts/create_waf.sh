#!/bin/bash

################################################################################
# AWS WAF Web ACL Creation Script
# Creates a basic WAF Web ACL for API Gateway protection (ASR-S4-3)
# Includes common rules and rate limiting
################################################################################

set -e

# Configuration
WAF_NAME="${1:-provesi-tracking-waf}"
AWS_REGION="${2:-us-east-1}"
RATE_LIMIT="${3:-2000}"

echo "═══════════════════════════════════════════════════════════════"
echo "AWS WAF Web ACL Creation"
echo "═══════════════════════════════════════════════════════════════"
echo "WAF Name:     $WAF_NAME"
echo "Region:       $AWS_REGION"
echo "Rate Limit:   $RATE_LIMIT requests/5 min per IP"
echo ""

# Check if Web ACL already exists
echo "[*] Checking for existing Web ACL..."
WAF_ID=$(aws wafv2 list-web-acls \
  --region "$AWS_REGION" \
  --scope REGIONAL \
  --query "WebACLs[?Name=='$WAF_NAME'].Id" \
  --output text)

if [ -n "$WAF_ID" ]; then
  echo "[!] Web ACL already exists: $WAF_ID"
  WAF_ARN=$(aws wafv2 list-web-acls \
    --region "$AWS_REGION" \
    --scope REGIONAL \
    --query "WebACLs[?Name=='$WAF_NAME'].ARN" \
    --output text)
  echo "[✓] Web ACL ARN: $WAF_ARN"
else
  echo "[*] Creating Web ACL: $WAF_NAME"
  
  # Create Web ACL with rate limiting and basic rules
  WAF_OUTPUT=$(aws wafv2 create-web-acl \
    --name "$WAF_NAME" \
    --region "$AWS_REGION" \
    --scope REGIONAL \
    --default-action Allow={} \
    --rules '[
      {
        "Name": "RateLimitRule",
        "Priority": 0,
        "Statement": {
          "RateBasedStatement": {
            "Limit": '"$RATE_LIMIT"',
            "AggregateKeyType": "IP"
          }
        },
        "Action": {
          "Block": {}
        },
        "VisibilityConfig": {
          "SampledRequestsEnabled": true,
          "CloudWatchMetricsEnabled": true,
          "MetricName": "RateLimitRule"
        }
      },
      {
        "Name": "AWSManagedRulesCommonRuleGroup",
        "Priority": 1,
        "OverrideAction": {
          "None": {}
        },
        "Statement": {
          "ManagedRuleGroupStatement": {
            "VendorName": "AWS",
            "Name": "AWSManagedRulesCommonRuleSet",
            "ExcludedRules": []
          }
        },
        "VisibilityConfig": {
          "SampledRequestsEnabled": true,
          "CloudWatchMetricsEnabled": true,
          "MetricName": "CommonRuleGroup"
        }
      }
    ]' \
    --visibility-config SampledRequestsEnabled=true,CloudWatchMetricsEnabled=true,MetricName="$WAF_NAME" \
    --tags Key=Environment,Value=provesi Key=Experiment,Value=ASR-S4 \
    --output json)
  
  WAF_ID=$(echo "$WAF_OUTPUT" | jq -r '.Summary.Id')
  WAF_ARN=$(echo "$WAF_OUTPUT" | jq -r '.Summary.ARN')
  
  echo "[✓] Web ACL created: $WAF_ID"
fi

echo ""
echo "═══════════════════════════════════════════════════════════════"
echo "WAF Setup Complete!"
echo "═══════════════════════════════════════════════════════════════"
echo ""
echo "Web ACL Details:"
echo "ID:  $WAF_ID"
echo "ARN: $WAF_ARN"
echo ""
echo "Next steps to associate with API Gateway:"
echo "1. Open AWS Console → API Gateway"
echo "2. Select your API → Settings"
echo "3. Scroll to WAF section"
echo "4. Click 'Associate Web ACL'"
echo "5. Select the Web ACL ARN created above"
echo ""
echo "Or use CLI:"
echo "aws apigatewayv2 associate-web-acl \\"
echo "  --resource-arn arn:aws:apigatewayv2:$AWS_REGION:ACCOUNT_ID:apis/API_ID \\"
echo "  --web-acl-arn '$WAF_ARN' \\"
echo "  --region $AWS_REGION"
echo ""
