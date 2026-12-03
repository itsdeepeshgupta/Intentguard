# IntentGuard Terraform

OpCo AIOPS Celebal Infrastructure as Code

## Overview

This repository contains the Terraform infrastructure configuration for the Celebal OpCo AIOPS environment. It creates a VPC connected to the EMEA Transit Gateway with private subnets for workload deployment.

## Infrastructure Architecture

```
┌─────────────────────────────────────────────────────────┐
│                    EMEA Transit Gateway                  │
└────────────────────────┬────────────────────────────────┘
                         │
                         │ TGW Attachment
                         │
        ┌────────────────▼─────────────────┐
        │  VPC: 10.10.0.0/26 (64 IPs)   │
        │   - Usable: 62 IPs               │
        └────────────────┬─────────────────┘
                         │
        ┌────────────────┼────────────────┬──────────────┐
        │                │                │              │
    ┌───▼────────┐  ┌────▼────────┐  ┌───▼────────┐
    │ Private1   │  │ Private2    │  │ Private3   │
    │ 10.90.12.  │  │ 10.90.12.   │  │ 10.90.12.  │
    │ 128/27     │  │ 160/28      │  │ 176/28     │
    │ 32 IPs     │  │ 16 IPs      │  │ 16 IPs     │
    │ (30 usable)│  │ (14 usable) │  │ (14 usable)│
    └────────────┘  └─────────────┘  └────────────┘
         │ AZ-a          │ AZ-b           │ AZ-c
```

## Network Configuration

### VPC Details
- **VPC CIDR:** `10.10.0.0/26`
- **Total IP Addresses:** 64
- **Usable IP Addresses:** 62
- **Region:** `eu-west-1`
- **DNS Domain:** `intentguard.net`
- **DNS Servers:** `10.10.255.1`, `10.10.255.2`, `10.10.255.3`

### Private Subnets

| Subnet | CIDR | Size | Usable IPs | AZ | Purpose |
|--------|------|------|------------|----|---------| 
| Private1 | `10.10.0.0/27` | 32 | 30 | eu-west-1a | Primary Workload |
| Private2 | `10.10.0.32/28` | 16 | 14 | eu-west-1b | Secondary Workload |
| Private3 | `10.10.0.48/28` | 16 | 14 | eu-west-1c | Tertiary Workload |

### Routing

All private subnets have routes configured as follows:

| Destination | Target | Type |
|-------------|--------|------|
| `0.0.0.0/0` | EMEA TGW | Transit Gateway |

### Security

- **Security Groups:** Default security group configured with:
  - Ingress: All internal traffic (TCP/UDP) from self
  - Ingress: Port 443 (HTTPS) from `10.0.0.0/8`
  - Egress: All traffic to `0.0.0.0/0`

- **Flow Logs:** Enabled for VPC with CloudWatch integration
  - Retention: 30 days
  - Aggregation Interval: 60 seconds

## Infrastructure Components

### VPC Module
- Terraform AWS VPC module
- 3 private subnets across 3 availability zones
- Flow logs with CloudWatch integration
- DHCP options configured for IntentGuard domain

### RAM Accepter
- Accepts TGW resource share from EMEA account
- Maps TGW ID for attachment

### TGW Attachment
- Attaches VPC to EMEA Transit Gateway
- DNS support enabled
- IPv6 support disabled
- Route table association disabled
- Route table propagation disabled

### Budget
- Monthly budget: $500 USD
- Alert threshold: 85%
- Recipients: owner@example.com, team@example.com

## Directory Structure

```
.
├── .github/workflows/terraform.yml
├── README.md
└── Infrastructure/
    └── main/
        ├── backend.tf
        ├── data.tf
        ├── main.tf
        ├── output.tf
        ├── variables.tf
        ├── versions-provider.tf
        ├── production.tfvars
        └── modules/
            ├── vpc/
            │   ├── vpc.tf
            │   ├── variables.tf
            │   └── outputs.tf
            ├── ram_accepter/
            │   ├── ram_accepter.tf
            │   ├── variables.tf
            │   └── output.tf
            └── tgw_attachment/
                ├── tgw_attachment.tf
                ├── variables.tf
                └── output.tf
```

## Requirements

- Terraform >= 1.0
- AWS Provider
- Kubernetes Provider
- Access to EMEA TGW resource share

## Usage

### Initialize Terraform
```bash
cd Infrastructure/main
terraform init -backend-config="address=<terraform-backend-url>" \
                -backend-config="lock_address=<terraform-backend-url>/lock" \
                -backend-config="unlock_address=<terraform-backend-url>/unlock"
```

### Plan Deployment
```bash
terraform plan -var-file=production.tfvars
```

### Apply Configuration
```bash
terraform apply -var-file=production.tfvars
```

## GitHub Actions Pipeline

`.github/workflows/terraform.yml` runs these jobs:

- **Validate:** `terraform fmt` and `terraform validate` (no AWS access needed)
- **Plan:** `terraform plan` on every pull request to `main`; the create/update/delete counts are commented on the pull request
- **Apply:** `terraform apply` after a merge to `main`, gated by the `production` environment (add required reviewers there)
- **Destroy:** manual only (Actions > Run workflow > `destroy`), gated by the `production-destroy` environment

### Required settings (repository > Settings)

- Secret `AWS_ROLE_PROD`: ARN of the IAM role GitHub assumes through OIDC (no long-lived AWS keys)
- Variable `TF_STATE_BUCKET`: S3 bucket that holds the Terraform state
- Environments `production` and `production-destroy`, with required reviewers

## Outputs

After successful deployment, the following outputs are available:

- `ram_source_shared_id`: Transit Gateway ID

## Tags

All resources are tagged with:
- `entity`: `emea-dc`
- `application-name`: `aws-edge-cel`
- `project`: `aws-edge-cel`
- `cost-center`: `cc-000-000`

## Documentation References

- **Celebal OpCo Architecture & Design:** [Google Docs](https://docs.google.com/document/d/REDACTED/edit?tab=t.0)

## Support

For issues or questions, contact:
- Owner: owner@example.com
- GIO EMEA Digital Engineering: team@example.com

## License

IntentGuard Internal Use Only

## Suggestions for a good README

Every project is different, so consider which of these sections apply to yours. The sections used in the template are suggestions for most open source projects. Also keep in mind that while a README can be too long and detailed, too long is better than too short. If you think your README is too long, consider utilizing another form of documentation rather than cutting out information.

## Name
Choose a self-explaining name for your project.

## Description
Let people know what your project can do specifically. Provide context and add a link to any reference visitors might be unfamiliar with. A list of Features or a Background subsection can also be added here. If there are alternatives to your project, this is a good place to list differentiating factors.

## Badges
On some READMEs, you may see small images that convey metadata, such as whether or not all the tests are passing for the project. You can use Shields to add some to your README. Many services also have instructions for adding a badge.

## Visuals
Depending on what you are making, it can be a good idea to include screenshots or even a video (you'll frequently see GIFs rather than actual videos). Tools like ttygif can help, but check out Asciinema for a more sophisticated method.

## Installation
Within a particular ecosystem, there may be a common way of installing things, such as using Yarn, NuGet, or Homebrew. However, consider the possibility that whoever is reading your README is a novice and would like more guidance. Listing specific steps helps remove ambiguity and gets people to using your project as quickly as possible. If it only runs in a specific context like a particular programming language version or operating system or has dependencies that have to be installed manually, also add a Requirements subsection.

## Usage
Use examples liberally, and show the expected output if you can. It's helpful to have inline the smallest example of usage that you can demonstrate, while providing links to more sophisticated examples if they are too long to reasonably include in the README.

## Support
Tell people where they can go to for help. It can be any combination of an issue tracker, a chat room, an email address, etc.

## Roadmap
If you have ideas for releases in the future, it is a good idea to list them in the README.

## Contributing
State if you are open to contributions and what your requirements are for accepting them.

For people who want to make changes to your project, it's helpful to have some documentation on how to get started. Perhaps there is a script that they should run or some environment variables that they need to set. Make these steps explicit. These instructions could also be useful to your future self.

You can also document commands to lint the code or run tests. These steps help to ensure high code quality and reduce the likelihood that the changes inadvertently break something. Having instructions for running tests is especially helpful if it requires external setup, such as starting a Selenium server for testing in a browser.

## Authors and acknowledgment
Show your appreciation to those who have contributed to the project.

## License
For open source projects, say how it is licensed.

## Project status
If you have run out of energy or time for your project, put a note at the top of the README saying that development has slowed down or stopped completely. Someone may choose to fork your project or volunteer to step in as a maintainer or owner, allowing your project to keep going. You can also make an explicit request for maintainers.
