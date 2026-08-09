# --- EKS Cluster ---

resource "aws_eks_cluster" "cnapp_cluster" {
  name     = "cnapp-cluster"
  version  = "1.31"
  role_arn = data.terraform_remote_state.foundation.outputs.eks_cluster_role_arn

  vpc_config {
    subnet_ids              = [aws_subnet.cnapp_private_subnet_a.id, aws_subnet.cnapp_private_subnet_b.id]
    security_group_ids      = [aws_security_group.cnapp_controlplane_sg.id]
    endpoint_private_access = true
    endpoint_public_access  = false
  }

  access_config {
    authentication_mode                         = "API"
    bootstrap_cluster_creator_admin_permissions = false
  }

  encryption_config {
    resources = ["secrets"]
    provider {
      key_arn = data.terraform_remote_state.foundation.outputs.kms_eks_key_arn
    }
  }

  enabled_cluster_log_types = ["api", "audit", "authenticator", "controllerManager", "scheduler"]

  tags = {
    Name = "cnapp-cluster"
  }
}

# --- EKS Access Entry ---

resource "aws_eks_access_entry" "cnapp_admin" {
  cluster_name  = aws_eks_cluster.cnapp_cluster.name
  principal_arn = data.terraform_remote_state.foundation.outputs.eks_admin_role_arn
  type          = "STANDARD"
}

resource "aws_eks_access_policy_association" "cnapp_admin" {
  cluster_name  = aws_eks_cluster.cnapp_cluster.name
  principal_arn = data.terraform_remote_state.foundation.outputs.eks_admin_role_arn
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"

  access_scope {
    type = "cluster"
  }
}

# --- Node Group ---

resource "aws_eks_node_group" "cnapp_nodes" {
  cluster_name    = aws_eks_cluster.cnapp_cluster.name
  node_group_name = "cnapp-nodes"
  node_role_arn   = data.terraform_remote_state.foundation.outputs.eks_node_role_arn
  subnet_ids      = [aws_subnet.cnapp_private_subnet_a.id, aws_subnet.cnapp_private_subnet_b.id]
  instance_types  = ["t3.medium"]
  ami_type        = "AL2_x86_64"
  capacity_type   = "ON_DEMAND"
  disk_size       = 20

  scaling_config {
    min_size     = 1
    desired_size = 2
    max_size     = 3
  }

  tags = {
    Name = "cnapp-nodes"
  }

  depends_on = [aws_eks_cluster.cnapp_cluster]
}

# --- Add-ons ---

resource "aws_eks_addon" "vpc_cni" {
  cluster_name = aws_eks_cluster.cnapp_cluster.name
  addon_name   = "vpc-cni"
  depends_on   = [aws_eks_node_group.cnapp_nodes]
}

resource "aws_eks_addon" "kube_proxy" {
  cluster_name = aws_eks_cluster.cnapp_cluster.name
  addon_name   = "kube-proxy"
  depends_on   = [aws_eks_node_group.cnapp_nodes]
}

resource "aws_eks_addon" "coredns" {
  cluster_name = aws_eks_cluster.cnapp_cluster.name
  addon_name   = "coredns"
  depends_on   = [aws_eks_node_group.cnapp_nodes]
}

resource "aws_eks_addon" "ebs_csi_driver" {
  cluster_name = aws_eks_cluster.cnapp_cluster.name
  addon_name   = "aws-ebs-csi-driver"
  depends_on   = [aws_eks_node_group.cnapp_nodes]
}

# --- OIDC Provider ---

data "tls_certificate" "cnapp_cluster" {
  url = aws_eks_cluster.cnapp_cluster.identity[0].oidc[0].issuer
}

resource "aws_iam_openid_connect_provider" "cnapp_cluster" {
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = [data.tls_certificate.cnapp_cluster.certificates[0].sha1_fingerprint]
  url             = aws_eks_cluster.cnapp_cluster.identity[0].oidc[0].issuer

  tags = {
    Name = "cnapp-cluster-oidc"
  }
}