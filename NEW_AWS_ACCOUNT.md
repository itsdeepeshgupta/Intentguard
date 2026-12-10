# Moving IntentGuard to a new AWS account

This guide sets up IntentGuard in a fresh AWS account, from an empty account to a working app. Every command is
listed in the order you run it. It also explains how GitHub Actions reaches AWS without any access key or secret key.

Run everything in WSL (Ubuntu). Values in `<...>` are yours to fill in. `<repo root>` is your local copy of this
repository: the folder that holds `scripts/` and `Infrastructure/`.

Time needed: about one hour, most of it waiting for `terraform apply` and the Docker builds.

---

## 1. What gets created, and by what

You do not create roles or servers by hand. One command (`scripts/intentguard.sh up`, step 3) runs the bootstrap
script and then `terraform apply`.

| What | Created by |
|---|---|
| S3 bucket for the Terraform state (`intentguard-prod-tfstate-<account id>`) | `scripts/bootstrap.sh` |
| GitHub OIDC identity provider (`token.actions.githubusercontent.com`) | `scripts/bootstrap.sh` |
| IAM role GitHub Actions uses (`intentguard-prod-github-oidc`) | `scripts/bootstrap.sh` |
| SSH key files in `.local/` (only if they do not exist yet) | `scripts/bootstrap.sh` |
| VPC, subnet, internet gateway, route table | Terraform |
| App server + Elastic IP, demo server, SSH key pair | Terraform |
| App server IAM role, policy and instance profile | Terraform |
| Security groups and their rules | Terraform |
| ECR repositories, Secrets Manager secret, DynamoDB tables, S3 data bucket | Terraform |
| IAM groups for user onboarding (`intentguard-readonly`, `-support`, `-billing`) | Terraform |

**Not created for you** (steps 4 to 7):

- The new role ARN and state bucket name in the GitHub repository settings.
- The values inside the app secret (ServiceNow URL and accounts, GitHub token, `SECRET_KEY`).
- The container images (built and pushed by `intentguard.sh images`).
- Access to the Claude model in Amazon Bedrock (a console setting, once per account).

---

## 2. How GitHub reaches AWS without keys (OIDC)

No AWS access key or secret key is stored in GitHub. GitHub proves who it is, and AWS hands out credentials that
expire after about an hour.

```
GitHub Actions job                      AWS account
------------------                      -----------
1. "I am repo deepeshmlgupta/Intentguard,
    branch main" (a signed token from
    GitHub's OIDC service)       ───────►  2. IAM checks the token:
                                              - signed by token.actions.githubusercontent.com? (the OIDC provider)
                                              - audience sts.amazonaws.com?
                                              - repo and branch/environment allowed by the role's trust policy?
                                 ◄───────  3. STS returns temporary credentials for the role (about 1 hour)
4. terraform plan / apply runs with them
5. The job ends, the credentials expire
```

What makes it work:

| Piece | Where | What it holds |
|---|---|---|
| `permissions: id-token: write` | `.github/workflows/terraform.yml` | lets the job ask GitHub for the signed token |
| `aws-actions/configure-aws-credentials` with `role-to-assume` | the same workflow | swaps the token for temporary AWS credentials |
| Secret `AWS_ROLE_PROD` | GitHub repository settings | only the **role ARN**. It is not a password: on its own it gives no access |
| OIDC identity provider | AWS IAM (created by `bootstrap.sh`) | tells AWS to trust tokens signed by GitHub |
| Trust policy of `intentguard-prod-github-oidc` | AWS IAM (created by `bootstrap.sh`) | which repo may use the role: `main`, pull requests, and the `production` / `production-destroy` environments |

A fork, another repository or another branch gets a token that does not match the trust policy, and AWS refuses it.

The app server does not use keys either: it uses its **instance profile** (the app IAM role Terraform creates).

### Where your access key and secret key are used

Only on **your own machine**, for step 3 (bootstrap and the first apply) and for the helper commands in step 6
(`images`, `deploy`, `seed`). They need **AdministratorAccess** in the new account, because bootstrap creates an IAM
role.

- Never put them in GitHub, in `production.tfvars`, or in `.local/my-secret.env`.
- When everything works, deactivate or delete them in IAM. Create new ones only when you need to run the helper
  commands again.
- Never paste them into a chat or a ticket.

---

## 3. Before you start: values to decide

Nothing below should be guessed. Write these down first.

| Value | Where it goes |
|---|---|
| New AWS account ID | only to check you are in the right account (step 0), and `DEFAULT_AWS_ACCOUNT_ID` (step 5) |
| Name of the app data bucket | `s3_bucket_name` in `production.tfvars` (step 1). S3 names are global, and the current value contains the **old** account number |
| Your current public IP | the SSH rule in `production.tfvars` (step 1) |
| GitHub repository | `deepeshmlgupta/Intentguard` (used as `GITHUB_REPO` and `-R` below) |

Tools on your machine: `aws` CLI v2, `terraform` 1.10 or newer, `docker` (Docker Desktop with WSL integration),
`python3`, `ssh`, `git` and `gh`.

The region is `ap-south-1` everywhere in the code. To use another region, see
[Using a region other than ap-south-1](#using-a-region-other-than-ap-south-1) before step 1.

---

## Step 0: Log the AWS CLI in to the new account

**Option A (recommended): a named profile**

```bash
aws configure --profile intentguard-new
# AWS Access Key ID:     <paste>
# AWS Secret Access Key: <paste>
# Default region name:   ap-south-1
# Default output format: json

export AWS_PROFILE=intentguard-new
aws sts get-caller-identity          # "Account" must be the NEW account ID
```

The keys are saved in `~/.aws/credentials` under this profile, apart from the old account.

**Option B: environment variables, for this terminal only**

```bash
export AWS_ACCESS_KEY_ID=<paste>
export AWS_SECRET_ACCESS_KEY=<paste>
export AWS_DEFAULT_REGION=ap-south-1
unset AWS_PROFILE                    # so an old profile is not used instead
aws sts get-caller-identity          # check the account
```

Option B leaves the keys in your shell history; option A does not.

Run `export AWS_PROFILE=intentguard-new` (or the option B lines) again in **every new terminal**, and check with
`aws sts get-caller-identity`. Every script works on whichever account this command shows.

---

## Step 1: Update the account-specific settings

```bash
cd <repo root>
nano Infrastructure/main/production.tfvars
```

1. `s3_bucket_name = "<new bucket name>"`
2. The SSH rule in `security_group_ingress`: replace the old IP with yours in **both** the key and the `cidr`:

   ```hcl
   "intentguard-app-sg/tcp-22-<ip with dashes>-32" = { security_group = "intentguard-app-sg", port = 22, protocol = "tcp", cidr = "<ip>/32" }
   ```

   Find your IP with `curl -s https://checkip.amazonaws.com`.
3. Leave `iam_users` empty: the agent adds users after approval.

---

## Step 2: Push the Terraform code to GitHub first

GitHub must have the same code you apply in step 3. Otherwise the next pipeline run would try to undo what you
created (for example, delete the IAM groups).

**If `<repo root>` is a git clone of the repository:**

```bash
cd <repo root>
git pull origin main                 # take changes merged on GitHub (for example by the agent's pull requests)
git status                           # .local/ must NOT be listed (it is in .gitignore)
git add -A
git commit -m "Set up for the new AWS account"
git push origin main
```

**If your working folder is not a git clone** (plain files): push through a fresh clone, so nothing merged on
GitHub is lost:

```bash
git clone https://github.com/deepeshmlgupta/Intentguard.git /tmp/intentguard-push
rsync -a --exclude .git --exclude .local --exclude .terraform --exclude '*.tfstate*' <working folder>/ /tmp/intentguard-push/
cd /tmp/intentguard-push
git diff                             # read every change: a line removed here is removed on GitHub
git status                           # .local/ must NOT be listed
git add -A
git commit -m "Set up for the new AWS account"
git push origin main
```

If `git diff` removes a line that GitHub has and your folder does not (for example a security group rule the agent
merged), add that line to your folder too, then repeat the `rsync`.

This push starts the pipeline once. Its Plan job fails because GitHub does not point at the new account yet. Step 4
fixes that.

---

## Step 3: Create everything in AWS

```bash
cd <repo root>
GITHUB_REPO=deepeshmlgupta/Intentguard ./scripts/intentguard.sh up
```

This:

1. Runs `bootstrap.sh`, which creates the state bucket, the OIDC provider, the role `intentguard-prod-github-oidc`
   (AdministratorAccess, trusted only by this repo) and the SSH key files if `.local/` has none.
2. Runs `terraform apply`, which creates the network, both servers, the app role, ECR, the secret, the tables, the
   data bucket, the security groups and the IAM groups.
3. Prints the values for the next steps. Copy them:

```
Secret   AWS_ROLE_PROD     = arn:aws:iam::<new account>:role/intentguard-prod-github-oidc
Variable TF_STATE_BUCKET   = intentguard-prod-tfstate-<new account>
App address:        http://<app address>
```

**Only the bootstrap part, on its own** (to run it before anything else, or to repeat it):

```bash
cd <repo root>
mkdir -p .local && cd .local
GITHUB_REPO=deepeshmlgupta/Intentguard AWS_REGION=ap-south-1 bash ../scripts/bootstrap.sh
```

Run it from `.local/`: it writes the SSH key files into the current folder, and the other scripts look for them in
`.local/`. Running it twice is safe: it skips what already exists.

**SSH key:** `.local/intentguard-prod-key` already exists, so it is reused and `ssh_public_key` in
`production.tfvars` already matches it. If bootstrap created **new** key files (on a fresh machine), paste the new
`.local/intentguard-prod-key.pub` contents into `ssh_public_key` and run `up` again.

---

## Step 4: Point GitHub at the new account

```bash
gh secret   set AWS_ROLE_PROD   -R deepeshmlgupta/Intentguard --body "<role ARN from step 3>"
gh variable set TF_STATE_BUCKET -R deepeshmlgupta/Intentguard --body "<state bucket from step 3>"
```

The environments `production` and `production-destroy` stay as they are.

**Check that GitHub can reach AWS without keys.** The run must pass and show `create: 0, update: 0, delete: 0`:

```bash
gh workflow run terraform.yml -R deepeshmlgupta/Intentguard -f action=plan
gh run watch -R deepeshmlgupta/Intentguard
```

Zero changes means GitHub, the state and your local apply all agree.

**Close pull requests made against the old account** (their plans used the old state). Check the list first, then
close the old ones:

```bash
gh pr list -R deepeshmlgupta/Intentguard --state open
gh pr close <number> -R deepeshmlgupta/Intentguard --delete-branch
```

---

## Step 5: Store the app settings in Secrets Manager

The app server reads its settings from the secret `intentguard-prod/app-config` when it starts. Keep them in
`.local/my-secret.env` (ignored by git), one `KEY=VALUE` per line:

| Key | New account? |
|---|---|
| `SECRET_KEY` | keep |
| `ALLOWED_ORIGINS` | **change** to `http://<app address>` from step 3 |
| `DEFAULT_AWS_ACCOUNT_ID` | **change** to the new account ID |
| `GITHUB_REPO`, `GITHUB_TOKEN` | keep (the token needs to read the repo and open pull requests) |
| `IG_POLL_INTERVAL_SECONDS` | keep |
| `SERVICENOW_INSTANCE_URL` | keep (same ServiceNow instance) |
| `SERVICENOW_USERNAME` / `_PASSWORD` (agent) | keep |
| `SERVICENOW_ADMIN_USERNAME` / `_PASSWORD` | keep |
| `SERVICENOW_EVIDENCE_USERNAME` / `_PASSWORD` | keep |
| `SERVICENOW_REQUESTER_USERNAME` / `_PASSWORD` | keep |
| `SERVICENOW_APPROVER_USERNAME` / `_PASSWORD` | keep |

Do not put AWS access keys in this file: the app server uses its instance role.

```bash
cd <repo root>
nano .local/my-secret.env
./scripts/intentguard.sh secret .local/my-secret.env
```

---

## Step 6: Build the images, deploy, create the login users

Start Docker Desktop first.

```bash
cd <repo root>
./scripts/intentguard.sh images      # builds backend + frontend and pushes them to the new ECR
./scripts/intentguard.sh deploy      # the app server pulls the images and starts the containers
./scripts/intentguard.sh seed        # creates the portal login users
./scripts/intentguard.sh status      # prints the app address
```

Open `http://<app address>` and sign in.

---

## Step 7: Turn on the AI model in Bedrock (console, once)

In the AWS console, open Amazon Bedrock in `ap-south-1`, then **Model access**. Request access to the Anthropic
Claude model in `BEDROCK_MODEL_ID` (Claude Haiku 4.5). Anthropic models ask for a short use-case form the first time
in each account. Without it the app still runs, but it uses fixed text templates instead of the AI.

ServiceNow needs no change: it is the same instance, so its catalog items, flow and users stay as they are.

---

## Step 8: Final check

| Check | How | Expected |
|---|---|---|
| Right account | `aws sts get-caller-identity` | the new account ID |
| GitHub can reach AWS | the manual `plan` run in step 4 | passes, 0 changes |
| App is up | open `http://<app address>` | the login page |
| End to end | raise an "Open Inbound Port" ticket for `intentguard-demo-sg` | intent written, manager approval, one-line pull request, plan check, merge, apply, ticket closed |

Then deactivate or delete the admin access key you used (see section 2).

---

## If something fails

| Error | Fix |
|---|---|
| `BucketAlreadyExists` on the data bucket | The name is taken somewhere in the world. Pick another `s3_bucket_name` and run `up` again |
| `AccessDenied` in step 3 | The access key needs AdministratorAccess in the new account |
| Wrong account in `get-caller-identity` | Run `export AWS_PROFILE=intentguard-new` again (or `unset AWS_PROFILE` for option B) |
| Plan in step 4 fails at "configure-aws-credentials" | `AWS_ROLE_PROD` or `TF_STATE_BUCKET` is wrong, or still has the old account's value |
| Plan in step 4 shows changes | GitHub has different code from what you applied: push `terraform-code` (step 2) |
| `images` cannot connect to Docker | Start Docker Desktop with WSL integration turned on |
| Login page does not open, or login fails | `ALLOWED_ORIGINS` does not match the app address. Fix it, run `secret` again, then `deploy` |

`up`, `secret` and `deploy` are safe to run again after a failure.

---

## Using a region other than ap-south-1

Change it in all of these places before step 1, and use the same region in step 0:

| File | Setting |
|---|---|
| `Infrastructure/main/production.tfvars` | `region`, and `AWS_REGION`, `APPLICATION_TAG_REGIONS`, `BEDROCK_REGION` in `app_backend_environment` |
| `Infrastructure/main/production.tfvars` | `BEDROCK_MODEL_ID`: the inference profile prefix depends on the region; copy the exact ID from the Bedrock console |
| `.github/workflows/terraform.yml` | `env.AWS_REGION` |
| your shell, when running the scripts | `export AWS_REGION=<region>` (the scripts default to `ap-south-1`) |

---

## The old account (optional)

Nothing is running there. The GitHub role and OIDC provider may still exist in it. They only trust this repository
and do nothing on their own. To remove them, log the CLI in to the **old** account and run:

```bash
aws sts get-caller-identity          # make sure this is the OLD account
cd <repo root>
./scripts/intentguard.sh down --all  # asks you to type "destroy"
```
