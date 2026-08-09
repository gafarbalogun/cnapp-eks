terraform {
  backend "s3" {
    key     = "foundation/terraform.tfstate"
    region  = "us-east-2"
    encrypt = true
    profile = "terraform"
  }

}
