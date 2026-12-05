# ============================================================================
# CONTRAEJEMPLO: la forma anterior FORMA un ciclo (terraform validate falla)
# ============================================================================
# Misma topología que examples/cloudfront-oac, pero la sentencia del OAC viaja en
# s3_buckets_config.policy_statements. Terraform trata la variable s3_buckets_config
# como un solo nodo: bucket -> var.s3_buckets_config -> distribución -> bucket.
#
#   terraform init -backend=false && terraform validate
#   -> Error: Cycle: ...
#
# No se ejecuta como parte de `terraform test`; es documentación ejecutable del problema.

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

provider "aws" {
  alias  = "project"
  region = "us-east-1"
}

module "s3" {
  source = "../../"

  providers = {
    aws.project = aws.project
  }

  client      = "acme"
  project     = "demo"
  environment = "dev"

  s3_buckets_config = {
    "frontend" = {
      policy_statements = [
        {
          sid     = "AllowCloudFrontOac"
          effect  = "Allow"
          actions = ["s3:GetObject"]

          principals = {
            type        = "Service"
            identifiers = ["cloudfront.amazonaws.com"]
          }

          condition = [
            {
              test     = "StringEquals"
              variable = "AWS:SourceArn"
              values   = ["arn:aws:cloudfront::123456789012:distribution/${terraform_data.distribution.id}"]
            }
          ]
        }
      ]
    }
  }
}

resource "terraform_data" "distribution" {
  input = module.s3.bucket_regional_domain_names["frontend"]
}
