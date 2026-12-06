#!/usr/bin/env bash
# One-time setup of the things Terraform cannot create for itself:
#   1. the S3 bucket that holds the Terraform state
#   2. the GitHub OIDC identity provider and the IAM role GitHub Actions assumes
#   3. the SSH key pair files (local only)
# Everything else (VPC, servers, security groups, IAM roles of the app, ECR, secrets, DynamoDB, S3) is created by
# Terraform itself when the GitHub Actions pipeline runs `terraform apply`.
#
# Run it once with AWS credentials of an admin user:
#   GITHUB_REPO=<owner>/<repo> ./scripts/bootstrap.sh
set -euo pipefail

: "${GITHUB_REPO:?Set GITHUB_REPO, for example GITHUB_REPO=deepeshmlgupta/Intentguard}"
OWNER="${GITHUB_REPO%%/*}"
REPO="${GITHUB_REPO##*/}"  # newer repositories put numeric ids in the login subject: owner@id/repo@id
REGION="${AWS_REGION:-ap-south-1}"
ROLE_NAME="${ROLE_NAME:-intentguard-prod-github-oidc}"
KEY_NAME="${KEY_NAME:-intentguard-prod-key}"

ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
BUCKET="${STATE_BUCKET:-intentguard-prod-tfstate-${ACCOUNT_ID}}"
echo "Account $ACCOUNT_ID, region $REGION, repo $GITHUB_REPO"

# ---------------------------------------------------------------- 1. state bucket
if aws s3api head-bucket --bucket "$BUCKET" 2>/dev/null; then
  echo "State bucket $BUCKET already exists"
else
  aws s3api create-bucket --bucket "$BUCKET" --region "$REGION" \
    --create-bucket-configuration "LocationConstraint=$REGION"
  aws s3api put-bucket-versioning --bucket "$BUCKET" --versioning-configuration Status=Enabled
  aws s3api put-bucket-encryption --bucket "$BUCKET" \
    --server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'
  aws s3api put-public-access-block --bucket "$BUCKET" \
    --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
  echo "Created state bucket $BUCKET"
fi

# ---------------------------------------------------------------- 2. GitHub OIDC provider and role
OIDC_ARN="arn:aws:iam::${ACCOUNT_ID}:oidc-provider/token.actions.githubusercontent.com"
if aws iam get-open-id-connect-provider --open-id-connect-provider-arn "$OIDC_ARN" >/dev/null 2>&1; then
  echo "OIDC provider already exists"
else
  aws iam create-open-id-connect-provider \
    --url https://token.actions.githubusercontent.com \
    --client-id-list sts.amazonaws.com \
    --thumbprint-list 6938fd4d98bab03faadb97b34396831e3780aea1
  echo "Created OIDC provider"
fi

TRUST="$(cat <<EOF
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Principal": {"Federated": "${OIDC_ARN}"},
    "Action": "sts:AssumeRoleWithWebIdentity",
    "Condition": {
      "StringEquals": {"token.actions.githubusercontent.com:aud": "sts.amazonaws.com"},
      "StringLike": {"token.actions.githubusercontent.com:sub": [
        "repo:${GITHUB_REPO}:ref:refs/heads/main",
        "repo:${GITHUB_REPO}:pull_request",
        "repo:${GITHUB_REPO}:environment:production",
        "repo:${GITHUB_REPO}:environment:production-destroy",
        "repo:${OWNER}@*/${REPO}@*:ref:refs/heads/main",
        "repo:${OWNER}@*/${REPO}@*:pull_request",
        "repo:${OWNER}@*/${REPO}@*:environment:production",
        "repo:${OWNER}@*/${REPO}@*:environment:production-destroy"
      ]}
    }
  }]
}
EOF
)"
if aws iam get-role --role-name "$ROLE_NAME" >/dev/null 2>&1; then
  aws iam update-assume-role-policy --role-name "$ROLE_NAME" --policy-document "$TRUST"
  echo "Updated role $ROLE_NAME"
else
  aws iam create-role --role-name "$ROLE_NAME" --assume-role-policy-document "$TRUST" >/dev/null
  echo "Created role $ROLE_NAME"
fi
# Terraform creates IAM roles, networking, servers and more, so the role needs broad rights.
# Narrow this policy later if you want to limit what the pipeline can do.
aws iam attach-role-policy --role-name "$ROLE_NAME" --policy-arn arn:aws:iam::aws:policy/AdministratorAccess
ROLE_ARN="arn:aws:iam::${ACCOUNT_ID}:role/${ROLE_NAME}"

# ---------------------------------------------------------------- 3. SSH key pair (local files)
if [ -f "$KEY_NAME" ]; then
  echo "Key file $KEY_NAME already exists, not replaced"
else
  ssh-keygen -t ed25519 -f "$KEY_NAME" -N "" -C "$KEY_NAME" >/dev/null
  chmod 600 "$KEY_NAME"
  echo "Created $KEY_NAME (private, keep it safe) and $KEY_NAME.pub"
fi

cat <<EOF

=================================================================
Done. Now set these in GitHub (repository > Settings):

  Secret   AWS_ROLE_PROD     = ${ROLE_ARN}
  Variable TF_STATE_BUCKET   = ${BUCKET}
  Environments: production and production-destroy (add required reviewers)

And paste the contents of ${KEY_NAME}.pub into ssh_public_key in
Infrastructure/main/production.tfvars:

$(cat "${KEY_NAME}.pub")
=================================================================
EOF
