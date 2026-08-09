output "kms_key_arn" {
  value = module.kms.key_arn
}

output "kms_eks_key_arn" {
  value = module.kms_eks.key_arn
}

output "state_bucket_name" {
  value = aws_s3_bucket.vuln_eks_terraform_state.id
}

output "eks_cluster_role_arn" {
  value = aws_iam_role.eks_cluster_role.arn
}

output "eks_node_role_arn" {
  value = aws_iam_role.eks_node_role.arn
}

output "eks_admin_role_arn" {
  value = aws_iam_role.eks_admin_role.arn
}

output "terraform_role_arn" {
  value = aws_iam_role.terraform_role.arn
}
