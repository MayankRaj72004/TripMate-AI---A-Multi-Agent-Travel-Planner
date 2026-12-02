provider "aws" {
  region = var.aws_region
}

# Terraform uses the AWS CLI credentials/profile already configured on the
# machine running Terraform. Do not put access keys in this file.
