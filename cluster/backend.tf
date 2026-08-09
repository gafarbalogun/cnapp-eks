terraform {
  backend "s3" {
    key     = "cluster/terraform.tfstate"
    region  = "us-east-2"
    encrypt = true
    profile = "terraform"
  }
}
