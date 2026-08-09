module "kms" {
  source  = "terraform-aws-modules/kms/aws"
  version = "1.3.0"

  description         = "KMS key for Terraform state bucket"
  enable_key_rotation = true

  key_owners         = ["arn:aws:iam::${var.account_id}:user/Gafar.ADMIN"]
  key_administrators = ["arn:aws:iam::${var.account_id}:user/Gafar.ADMIN"]
  key_users          = ["arn:aws:iam::${var.account_id}:user/Gafar.ADMIN"]

  aliases = ["vuln-state"]
}

module "kms_eks" {
  source  = "terraform-aws-modules/kms/aws"
  version = "1.3.0"

  description         = "KMS key for EKS secrets encryption"
  enable_key_rotation = true

  key_owners         = ["arn:aws:iam::${var.account_id}:user/Gafar.ADMIN"]
  key_administrators = ["arn:aws:iam::${var.account_id}:user/Gafar.ADMIN"]
  key_users = [
    "arn:aws:iam::${var.account_id}:user/Gafar.ADMIN",
    "arn:aws:iam::${var.account_id}:role/gafar.eks.cluster"
  ]

  aliases = ["vuln-eks-secrets"]
}
