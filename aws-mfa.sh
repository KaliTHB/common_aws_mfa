#!/usr/bin/env bash
# Source this file:  source ./aws-mfa.sh
# Prompts for long-term IAM user keys and an MFA code without saving them to disk.
# On success, exports temporary STS credentials into the current shell.
# AKIA6KBKYC2SICZ26EC7
# X8LPN0qTHY83ajtZSPd56CdosAbYHdJFxiqzxCGb

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  echo "Please source this script so credentials remain in your current shell:"
  echo "  source ./aws-mfa.sh"
  exit 1
fi

set +x 2>/dev/null  # Avoid accidentally echoing secrets if shell tracing was enabled.

REGION="ap-south-1"
MFA_SERIAL="arn:aws:iam::983637169828:mfa/tmc_user"
DURATION_SECONDS="43200"

printf 'AWS Access Key ID: '
IFS= read -r BASE_ACCESS_KEY
printf 'AWS Secret Access Key: '
IFS= read -r -s BASE_SECRET_KEY
printf '\nMFA code: '
IFS= read -r -s MFA_CODE
printf '\n'

if [[ -z "$BASE_ACCESS_KEY" || -z "$BASE_SECRET_KEY" || ! "$MFA_CODE" =~ ^[0-9]{6}$ ]]; then
  echo "ERROR: Access key, secret key, or 6-digit MFA code is missing/invalid."
  unset BASE_ACCESS_KEY BASE_SECRET_KEY MFA_CODE
  return 1
fi

# Use the manually entered long-term IAM user keys for this STS request.
#export AWS_ACCESS_KEY_ID="$BASE_ACCESS_KEY"
#export AWS_SECRET_ACCESS_KEY="$BASE_SECRET_KEY"
export AWS_ACCESS_KEY_ID="AKIA6KBKYC2SICZ26EC7"
export AWS_SECRET_ACCESS_KEY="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"
unset AWS_SESSION_TOKEN
export AWS_DEFAULT_REGION="$REGION"

CREDS="$(aws sts get-session-token \
  --serial-number "$MFA_SERIAL" \
  --token-code "$MFA_CODE" \
  --duration-seconds "$DURATION_SECONDS" \
  --query 'Credentials.[AccessKeyId,SecretAccessKey,SessionToken]' \
  --output text)"
AWS_STATUS=$?

unset BASE_ACCESS_KEY BASE_SECRET_KEY MFA_CODE

if [[ $AWS_STATUS -ne 0 || -z "$CREDS" || "$CREDS" == *"None"* ]]; then
  echo "ERROR: MFA authentication failed. No temporary credentials were installed."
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
