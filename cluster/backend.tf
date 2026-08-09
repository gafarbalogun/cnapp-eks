terraform {
  backend "s3" {
    key     = "cluster/terraform.tfstate"
    region  = "us-east-1"
    encrypt = true
    profile = "cnapp"
  }
}
