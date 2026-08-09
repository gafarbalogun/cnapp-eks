data "terraform_remote_state" "foundation" {
  backend = "s3"
  config = {
    bucket  = "vuln-eks-terraform-state-${var.account_id}"
    key     = "foundation/terraform.tfstate"
    region  = var.region
    profile = "terraform"
  }
}
