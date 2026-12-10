# IntentGuard Terraform

Infrastructure as code for IntentGuard: one VPC with a public subnet, two EC2 servers, and the supporting
ECR, Secrets Manager, DynamoDB and S3 resources. There is no domain, no load balancer and no Transit Gateway.

Setting it up in a different AWS account? Follow [NEW_AWS_ACCOUNT.md](NEW_AWS_ACCOUNT.md).

## What Terraform creates

| Area | Resources |
|---|---|
| Network | VPC `10.0.0.0/16`, public subnet `10.0.1.0/24`, internet gateway, public route table |
| Security groups | `intentguard-app-sg` (80 from anywhere, 22 from the admin IP), `intentguard-demo-sg` (empty at first) |
| App server | EC2 `intentguard-prod-app` (t3.medium, 30 GB gp3) + Elastic IP, IAM role and instance profile (Bedrock, ECR pull, secret read, DynamoDB) |
| Demo server | EC2 `intentguard-prod-demo` (t3.micro, 8 GB gp3), attached to `intentguard-demo-sg` |
| Shared | SSH key pair `intentguard-prod-key`, Ubuntu 24.04 LTS AMI (Canonical) looked up by name; log in as `ubuntu` |
| Images, data, secrets | ECR repos `intentguard-frontend` and `intentguard-backend`, secret `intentguard-prod/app-config`, DynamoDB tables, S3 bucket |

The app is reached at `http://<app_server_public_ip>` (see the `app_server_public_ip` output). The server runs the
frontend, the backend and a small nginx on port 80 (`/api/` and `/auth/` go to the backend, everything else to the
frontend). `/opt/intentguard/deploy.sh` on the server pulls the latest images and restarts them.

The demo server exists to show the agent opening a port: a ServiceNow "Open Inbound Port" request makes the agent add
one line to `security_group_ingress` in `production.tfvars` through a pull request.

## Created before the first run (one script)

`GITHUB_REPO=<owner>/<repo> ./scripts/bootstrap.sh` (run once with AWS admin credentials) creates the state bucket,
the GitHub OIDC provider and role, and the SSH key files, then prints the values to set in GitHub. Everything else
(VPC, servers, security groups, IAM roles of the app, ECR, secret, DynamoDB, S3) is created by `terraform apply`
through the pipeline.

| What | Name |
|---|---|
| S3 state bucket | set as the `TF_STATE_BUCKET` repository variable |
| GitHub OIDC IAM role | set as the `AWS_ROLE_PROD` repository secret |
| SSH key pair (local files) | `intentguard-prod-key` and `.pub`; paste the `.pub` contents into `ssh_public_key` |

## Fill in before applying (marked `REPLACE` in `Infrastructure/main/production.tfvars`)

- `ssh_public_key`: contents of `intentguard-prod-key.pub`
- the SSH rule in `security_group_ingress`: your own public IP, as `<ip>/32` (the rule key contains the IP too)
- `BEDROCK_MODEL_ID` in `app_backend_environment`
- After the first apply: the keys of the secret `intentguard-prod/app-config` (SECRET_KEY, ServiceNow URL and
  credentials, GitHub token), then push the images and run `/opt/intentguard/deploy.sh`

## Directory structure

```
.
├── .github/workflows/terraform.yml
├── scripts/bootstrap.sh
└── Infrastructure/main/
    ├── main.tf, variables.tf, output.tf, versions-provider.tf, backend.tf
    ├── production.tfvars
    ├── templates/app_user_data.sh.tftpl   (what the app server runs at first boot)
    └── modules/  vpc, ec2, security_group, ecr, secrets_manager, dynamodb, s3
```

## GitHub Actions pipeline

`.github/workflows/terraform.yml`:

- **Validate:** `terraform fmt` and `terraform validate`
- **Plan:** on every pull request to `main`; the create/update/delete counts are commented on the pull request
- **Apply:** after a merge to `main`, gated by the `production` environment (add required reviewers there)
- **Destroy:** manual only, gated by the `production-destroy` environment

Required repository settings: secret `AWS_ROLE_PROD`, variable `TF_STATE_BUCKET`, and the two environments above.

## Local use

```bash
cd Infrastructure/main
terraform init -backend-config="bucket=<state-bucket>" -backend-config="key=intentguard/production.tfstate" \
               -backend-config="region=ap-south-1" -backend-config="use_lockfile=true"
terraform plan -var-file=production.tfvars
```

## One script for everything

`scripts/intentguard.sh up|secret|images|deploy|seed|status|down` wraps all the steps above. `down` deletes everything
Terraform created (it asks you to type `destroy`); `down --all` also removes the state bucket and the GitHub role.
