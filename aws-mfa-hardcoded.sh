#!/usr/bin/env bash
# Usage:
#   source ./aws-mfa-hardcoded.sh 123456
#
# IMPORTANT:
# Replace the two placeholder values below with your IAM user's long-term
# access key and secret key. This stores them in plaintext in this file.
# Keep this file private and NEVER commit it to Git or share it.

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  echo "This script must be sourced so credentials remain in your current shell."
  echo "Usage: source ./aws-mfa-hardcoded.sh 123456"
  exit 1
fi

set +x 2>/dev/null

REGION="ap-south-1"
MFA_SERIAL="arn:aws:iam::983637169828:mfa/kali"
DURATION_SECONDS="43200"

# Replace these placeholders with your IAM user's long-term credentials.
BASE_ACCESS_KEY="REPLACE_WITH_IAM_ACCESS_KEY_ID"
BASE_SECRET_KEY="REPLACE_WITH_IAM_SECRET_ACCESS_KEY"

MFA_CODE="${1:-}"

if [[ "$BASE_ACCESS_KEY" == "REPLACE_WITH_IAM_ACCESS_KEY_ID" ||
      "$BASE_SECRET_KEY" == "REPLACE_WITH_IAM_SECRET_ACCESS_KEY" ]]; then
  echo "ERROR: Edit BASE_ACCESS_KEY and BASE_SECRET_KEY in this file first."
  return 1
fi

if [[ ! "$MFA_CODE" =~ ^[0-9]{6}$ ]]; then
  echo "ERROR: Provide the current 6-digit MFA code as the source argument."
  echo "Usage: source ./aws-mfa-hardcoded.sh 123456"
  unset MFA_CODE
  return 1
fi

# Ensure the STS call uses the long-term IAM user keys, not old session keys.
export AWS_ACCESS_KEY_ID="$BASE_ACCESS_KEY"
export AWS_SECRET_ACCESS_KEY="$BASE_SECRET_KEY"
unset AWS_SESSION_TOKEN
export AWS_DEFAULT_REGION="$REGION"

CREDS="$(aws sts get-session-token \
  --serial-number "$MFA_SERIAL" \
  --token-code "$MFA_CODE" \
  --duration-seconds "$DURATION_SECONDS" \
  --query 'Credentials.[AccessKeyId,SecretAccessKey,SessionToken]' \
  --output text)"
AWS_STATUS=$?

unset MFA_CODE BASE_ACCESS_KEY BASE_SECRET_KEY

if [[ $AWS_STATUS -ne 0 || -z "$CREDS" || "$CREDS" == *"None"* ]]; then
  echo "ERROR: MFA authentication failed. Check the key pair, MFA ARN/code, and IAM permissions."
  unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN CREDS
  return 1
fi

read -r TEMP_ACCESS_KEY TEMP_SECRET_KEY TEMP_SESSION_TOKEN <<< "$CREDS"
unset CREDS

if [[ -z "$TEMP_ACCESS_KEY" || -z "$TEMP_SECRET_KEY" || -z "$TEMP_SESSION_TOKEN" ]]; then
  echo "ERROR: AWS returned incomplete temporary credentials."
  unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN
  unset TEMP_ACCESS_KEY TEMP_SECRET_KEY TEMP_SESSION_TOKEN
  return 1
fi

export AWS_ACCESS_KEY_ID="$TEMP_ACCESS_KEY"
export AWS_SECRET_ACCESS_KEY="$TEMP_SECRET_KEY"
export AWS_SESSION_TOKEN="$TEMP_SESSION_TOKEN"
unset TEMP_ACCESS_KEY TEMP_SECRET_KEY TEMP_SESSION_TOKEN

echo "MFA authentication successful. Temporary credentials are active in this shell."
aws sts get-caller-identity
