/*module "s3_bucket" {
  source  = "terraform-aws-modules/s3-bucket/aws"
  version = "~> 4.0"

  bucket = "cnapp-eks-terraform-state-${var.account_id}"

  # state bucket should not be public
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true

  # keep every version of the state file
  versioning = {
    enabled = true
  }

  # encrypt with the KMS key we created
  server_side_encryption_configuration = {
    rule = {
      apply_server_side_encryption_by_default = {
        kms_master_key_id = module.kms.key_arn
        sse_algorithm     = "aws:kms"
      }
    }
  }
}

*/
resource "aws_s3_bucket" "cnapp_eks_terraform_state" {
  bucket = "cnapp-eks-terraform-state-${var.account_id}"

  tags = {
    Name = "Foundation and Cluster State"
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_s3_bucket_public_access_block" "cnapp_eks_terraform_state" {
  bucket                  = aws_s3_bucket.cnapp_eks_terraform_state.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "cnapp_eks_terraform_state" {
  bucket = aws_s3_bucket.cnapp_eks_terraform_state.id

  rule {
    apply_server_side_encryption_by_default {
      kms_master_key_id = module.kms.key_arn
      sse_algorithm     = "aws:kms"
    }
  }
}

