variable "account_id" {
  # supply via -var or a gitignored terraform.tfvars; not committed
}

variable "region" {
  default = "us-east-2"
}

variable "admin_cidr" {
  description = "Single source CIDR allowed to reach the public EKS API endpoint, e.g. \"203.0.113.4/32\""
  type        = string
}
