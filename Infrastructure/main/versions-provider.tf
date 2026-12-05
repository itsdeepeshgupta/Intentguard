terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = var.default_tags
  }
}

### Used by the EC2 instances (same region and tags as the default provider)
provider "aws" {
  alias  = "ec2_instance"
  region = var.region

  default_tags {
    tags = var.default_tags
  }
}

data "aws_default_tags" "tags" {}
