#!/usr/bin/env bash
# One file to build or remove everything IntentGuard needs in AWS.
#
#   ./scripts/intentguard.sh up       create everything (state bucket, GitHub role, VPC, servers, ECR, secret, tables, S3)
#   ./scripts/intentguard.sh secret <file.env>   store the app settings (KEY=VALUE lines) in the Secrets Manager secret
#   ./scripts/intentguard.sh images   build the backend and frontend images and push them to ECR
#   ./scripts/intentguard.sh deploy   pull the new images on the app server and restart the containers
#   ./scripts/intentguard.sh seed     create the portal login users in DynamoDB (runs inside the backend container)
#   ./scripts/intentguard.sh status   show what exists and the app address
#   ./scripts/intentguard.sh down     DELETE everything Terraform created (type the word "destroy" to confirm)
#   ./scripts/intentguard.sh down --all   also delete the state bucket, the GitHub role and the OIDC provider
#
# Needs: aws CLI (logged in as an admin), terraform, docker (for `images`), python3, ssh.
# Settings (all optional, shown with defaults):
#   GITHUB_REPO   owner/repo (needed by `up`)           AWS_REGION=ap-south-1
#   BACKEND_DIR=<repo>/../backend  FRONTEND_DIR=<repo>/../frontend
#   SSH_KEY=<repo>/.local/intentguard-prod-key          APP_USER=ubuntu
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
TF_DIR="$ROOT/Infrastructure/main"
VAR_FILE="production.tfvars"
REGION="${AWS_REGION:-ap-south-1}"
export AWS_DEFAULT_REGION="$REGION"
ROLE_NAME="${ROLE_NAME:-intentguard-prod-github-oidc}"
SECRET_NAME="${SECRET_NAME:-intentguard-prod/app-config}"
BACKEND_DIR="${BACKEND_DIR:-$ROOT/../backend}"
FRONTEND_DIR="${FRONTEND_DIR:-$ROOT/../frontend}"
SSH_KEY="${SSH_KEY:-$ROOT/.local/intentguard-prod-key}"
APP_USER="${APP_USER:-ubuntu}"

need() { command -v "$1" >/dev/null || { echo "Missing tool: $1"; exit 1; }; }
account() { aws sts get-caller-identity --query Account --output text; }
bucket() { echo "${STATE_BUCKET:-intentguard-prod-tfstate-$(account)}"; }

tf_init() {
  need terraform
  ( cd "$TF_DIR" && terraform init -input=false \
      -backend-config="bucket=$(bucket)" -backend-config="key=intentguard/production.tfstate" \
      -backend-config="region=$REGION" -backend-config="use_lockfile=true" >/dev/null )
}
tf_out() { ( cd "$TF_DIR" && terraform output -raw "$1" 2>/dev/null ); }

empty_bucket() {  # delete every object version and delete marker, then the bucket's contents are gone
  local b="$1" out
  aws s3api head-bucket --bucket "$b" 2>/dev/null || return 0
  while :; do
    out="$(aws s3api list-object-versions --bucket "$b" --max-items 500 \
      --query '{Objects: [Versions[], DeleteMarkers[]][].{Key:Key,VersionId:VersionId}}' --output json 2>/dev/null || echo '{}')"
    if ! python3 -c 'import json,sys; d=json.loads(sys.argv[1]); sys.exit(0 if d.get("Objects") else 1)' "$out"; then break; fi
    aws s3api delete-objects --bucket "$b" --delete "$out" >/dev/null
  done
}

cmd_up() {
  need aws; need terraform
  : "${GITHUB_REPO:?Set GITHUB_REPO, for example GITHUB_REPO=deepeshmlgupta/Intentguard}"
  mkdir -p "$ROOT/.local"
  echo "== 1/3 one-time setup (state bucket, GitHub role, key files)"
  ( cd "$ROOT/.local" && GITHUB_REPO="$GITHUB_REPO" AWS_REGION="$REGION" bash "$HERE/bootstrap.sh" )
  echo "== 2/3 terraform apply"
  tf_init
  ( cd "$TF_DIR" && terraform apply -var-file="$VAR_FILE" -auto-approve )
  echo "== 3/3 done"
  cmd_status
  cat <<EOF

Next:  ./scripts/intentguard.sh secret <your-secret.env>
       ./scripts/intentguard.sh images
       ./scripts/intentguard.sh deploy
       ./scripts/intentguard.sh seed
EOF
}

cmd_secret() {
  need aws; need python3
  local file="${1:?Usage: intentguard.sh secret <file.env>}"
  [ -f "$file" ] || { echo "No such file: $file"; exit 1; }
  mkdir -p "$ROOT/.local"
  python3 -c '
import json, sys
d = {}
for line in open(sys.argv[1], encoding="utf-8"):
    line = line.strip()
    if line and not line.startswith("#") and "=" in line:
        k, v = line.split("=", 1)
        d[k.strip()] = v.strip().strip(chr(34)).strip(chr(39))
print(json.dumps(d))
' "$file" > "$ROOT/.local/secret.json"
  aws secretsmanager put-secret-value --secret-id "$SECRET_NAME" --secret-string "file://$ROOT/.local/secret.json" >/dev/null
  rm -f "$ROOT/.local/secret.json"
  echo "Stored the keys of $file in $SECRET_NAME."
}

cmd_images() {
  need aws; need docker
  local reg tag="${IMAGE_TAG:-latest}"
  reg="$(account).dkr.ecr.$REGION.amazonaws.com"
  aws ecr get-login-password | docker login --username AWS --password-stdin "$reg" >/dev/null
  docker build -t "$reg/intentguard-backend:$tag" "$BACKEND_DIR"
  docker build -t "$reg/intentguard-frontend:$tag" "$FRONTEND_DIR"
  docker push "$reg/intentguard-backend:$tag"
  docker push "$reg/intentguard-frontend:$tag"
}

app_ssh() {
  need ssh
  local ip; ip="$(tf_out app_server_public_ip)"
  [ -n "$ip" ] || { echo "The app server does not exist yet. Run: intentguard.sh up"; exit 1; }
  ssh -i "$SSH_KEY" -o StrictHostKeyChecking=accept-new "$APP_USER@$ip" "$@"
}
cmd_deploy() { tf_init; app_ssh "sudo /opt/intentguard/deploy.sh"; echo "Open http://$(tf_out app_server_public_ip)"; }
cmd_seed()   { tf_init; app_ssh "sudo docker exec backend python -m app.utility.seed_users"; }

cmd_status() {
  tf_init
  echo "App address:        http://$(tf_out app_server_public_ip)"
  echo "Demo server IP:     $(tf_out demo_server_public_ip)"
  echo "App server id:      $(tf_out app_server_instance_id)"
  echo "Demo server id:     $(tf_out demo_server_instance_id)"
  ( cd "$TF_DIR" && terraform state list | wc -l | xargs echo "Terraform resources:" )
}

cmd_down() {
  need aws; need terraform
  local all=false; [ "${1:-}" = "--all" ] && all=true
  echo "This DELETES everything in AWS account $(account), region $REGION that Terraform created for IntentGuard:"
  echo "servers, Elastic IP, VPC, security groups, ECR repos and images, DynamoDB tables (all tickets/users), the S3 bucket, the secret."
  $all && echo "--all: also the Terraform state bucket, the GitHub OIDC role and provider."
  read -r -p 'Type the word "destroy" to continue: ' answer
  [ "$answer" = "destroy" ] || { echo "Cancelled."; exit 1; }

  if aws s3api head-bucket --bucket "$(bucket)" 2>/dev/null; then
    tf_init
    echo "== emptying ECR repositories and the app S3 bucket (Terraform cannot delete them while they hold data)"
    for repo in $(aws ecr describe-repositories --query 'repositories[?starts_with(repositoryName, `intentguard-`)].repositoryName' --output text); do
      ids="$(aws ecr list-images --repository-name "$repo" --query 'imageIds' --output json)"
      [ "$ids" = "[]" ] || aws ecr batch-delete-image --repository-name "$repo" --image-ids "$ids" >/dev/null
    done
    s3_name="$(tf_out s3_bucket_name || true)"
    [ -z "$s3_name" ] || empty_bucket "$s3_name"
    echo "== terraform destroy"
    ( cd "$TF_DIR" && terraform destroy -var-file="$VAR_FILE" -auto-approve )
  else
    echo "No state bucket found, nothing for Terraform to destroy."
  fi

  echo "== removing the secret now instead of after its 30-day recovery window"
  aws secretsmanager delete-secret --secret-id "$SECRET_NAME" --force-delete-without-recovery >/dev/null 2>&1 || true

  if $all; then
    echo "== removing the bootstrap resources"
    empty_bucket "$(bucket)"
    aws s3api delete-bucket --bucket "$(bucket)" 2>/dev/null || true
    aws iam detach-role-policy --role-name "$ROLE_NAME" --policy-arn arn:aws:iam::aws:policy/AdministratorAccess 2>/dev/null || true
    aws iam delete-role --role-name "$ROLE_NAME" 2>/dev/null || true
    aws iam delete-open-id-connect-provider \
      --open-id-connect-provider-arn "arn:aws:iam::$(account):oidc-provider/token.actions.githubusercontent.com" 2>/dev/null || true
  fi
  echo "Done. Check the AWS console (EC2, VPC, DynamoDB, S3, ECR) to confirm nothing is left."
}

case "${1:-}" in
  up) cmd_up ;;
  secret) shift; cmd_secret "$@" ;;
  images) cmd_images ;;
  deploy) cmd_deploy ;;
  seed) cmd_seed ;;
  status) cmd_status ;;
  down) shift; cmd_down "$@" ;;
  *) sed -n '2,16p' "${BASH_SOURCE[0]}" ;;
esac
