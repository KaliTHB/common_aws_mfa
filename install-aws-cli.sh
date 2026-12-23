#!/usr/bin/env bash
set -Eeuo pipefail

# Install AWS CLI v2 on Ubuntu/Debian Linux.
# Run with: bash install-aws-cli.sh

if ! command -v sudo >/dev/null 2>&1; then
  echo "Error: sudo is required. Install it or run this script as root." >&2
  exit 1
fi

if ! command -v curl >/dev/null 2>&1 || ! command -v unzip >/dev/null 2>&1; then
  echo "Installing required packages (curl and unzip)..."
  sudo apt-get update
  sudo apt-get install -y curl unzip
fi

case "$(uname -m)" in
  x86_64)
    AWS_ARCH="x86_64"
    ;;
  aarch64|arm64)
    AWS_ARCH="aarch64"
    ;;
  *)
    echo "Unsupported CPU architecture: $(uname -m)" >&2
    exit 1
    ;;
esac

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

echo "Downloading AWS CLI v2 for Linux ${AWS_ARCH}..."
curl --fail --silent --show-error --location \
  "https://awscli.amazonaws.com/awscli-exe-linux-${AWS_ARCH}.zip" \
  --output "${TMP_DIR}/awscliv2.zip"

unzip -q "${TMP_DIR}/awscliv2.zip" -d "$TMP_DIR"

echo "Installing AWS CLI..."
sudo "${TMP_DIR}/aws/install" --update

echo
echo "Installed version:"
aws --version

echo
echo "AWS CLI installation completed."
echo "Next, authenticate using your organization's approved method."
echo "For example, use: aws configure   (only if access keys are approved)"
echo "Verify identity with: aws sts get-caller-identity"
