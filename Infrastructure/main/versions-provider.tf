terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"

    }

    kubernetes = {
      source = "hashicorp/kubernetes"
    }

  }
  #required_version = "~> 1.0.0"
}


provider "aws" {
  region = "eu-west-1"
  #assume_role {
  #  role_arn = var.AWS_ROLE
  #}



  default_tags {
    ############################## tags to be modified at the beginning of the project ############### 
    tags = {
      entity            = "global-io"
      application-name  = "ai-orchestrator"
      project           = "ai-orchestrator-celebal"
      cost-center       = "cc-000-000"
      #Environment      = "${var.ENVIRONMENT}"
      #Support-team     = "dig_eng"
      #Sla_tier         = "gold"
      #"terraform_true" = "true"

    }
  }
}

data "aws_default_tags" "tags" {}
