# --- EKS Cluster ---

resource "aws_eks_cluster" "vuln_cluster" {
  name     = "vuln-cluster"
  version  = "1.31"
  role_arn = data.terraform_remote_state.foundation.outputs.eks_cluster_role_arn

  vpc_config {
    subnet_ids              = [aws_subnet.vuln_private_subnet_a.id, aws_subnet.vuln_private_subnet_b.id]
    security_group_ids      = [aws_security_group.vuln_controlplane_sg.id]
    endpoint_private_access = true
    endpoint_public_access  = true
    public_access_cidrs     = [var.admin_cidr]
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
    Name = "vuln-cluster"
  }
}

# --- EKS Access Entry ---

resource "aws_eks_access_entry" "gafar_admin" {
  cluster_name  = aws_eks_cluster.vuln_cluster.name
  principal_arn = data.terraform_remote_state.foundation.outputs.eks_admin_role_arn
  type          = "STANDARD"
}

resource "aws_eks_access_policy_association" "gafar_admin" {
  cluster_name  = aws_eks_cluster.vuln_cluster.name
  principal_arn = data.terraform_remote_state.foundation.outputs.eks_admin_role_arn
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"

  access_scope {
    type = "cluster"
  }
}

resource "aws_eks_access_entry" "gafar_cli" {
  cluster_name  = aws_eks_cluster.vuln_cluster.name
  principal_arn = "arn:aws:iam::${var.account_id}:user/gafar-cli"
  type          = "STANDARD"
}

resource "aws_eks_access_policy_association" "gafar_cli" {
  cluster_name  = aws_eks_cluster.vuln_cluster.name
  principal_arn = "arn:aws:iam::${var.account_id}:user/gafar-cli"
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"

  access_scope {
    type = "cluster"
  }
}

# --- Node Group ---

resource "aws_eks_node_group" "vuln_node_group" {
  cluster_name    = aws_eks_cluster.vuln_cluster.name
  node_group_name = "vuln-node-group"
  node_role_arn   = data.terraform_remote_state.foundation.outputs.eks_node_role_arn
  subnet_ids      = [aws_subnet.vuln_private_subnet_a.id, aws_subnet.vuln_private_subnet_b.id]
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
    Name = "vuln-node-group"
  }

  depends_on = [aws_eks_cluster.vuln_cluster]
}

# --- Add-ons ---

resource "aws_eks_addon" "vpc_cni" {
  cluster_name = aws_eks_cluster.vuln_cluster.name
  addon_name   = "vpc-cni"
  depends_on   = [aws_eks_node_group.vuln_node_group]
}

resource "aws_eks_addon" "kube_proxy" {
  cluster_name = aws_eks_cluster.vuln_cluster.name
  addon_name   = "kube-proxy"
  depends_on   = [aws_eks_node_group.vuln_node_group]
}

resource "aws_eks_addon" "coredns" {
  cluster_name = aws_eks_cluster.vuln_cluster.name
  addon_name   = "coredns"
  depends_on   = [aws_eks_node_group.vuln_node_group]
}

resource "aws_eks_addon" "ebs_csi_driver" {
  cluster_name             = aws_eks_cluster.vuln_cluster.name
  addon_name               = "aws-ebs-csi-driver"
  service_account_role_arn = aws_iam_role.ebs_csi_driver.arn
  depends_on               = [aws_eks_node_group.vuln_node_group]
}

# --- OIDC Provider ---

data "tls_certificate" "vuln_cluster" {
  url = aws_eks_cluster.vuln_cluster.identity[0].oidc[0].issuer
}

resource "aws_iam_openid_connect_provider" "vuln_cluster" {
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = [data.tls_certificate.vuln_cluster.certificates[0].sha1_fingerprint]
  url             = aws_eks_cluster.vuln_cluster.identity[0].oidc[0].issuer

  tags = {
    Name = "vuln-cluster-oidc"
  }
}

# --- IRSA Role: EBS CSI Driver ---
# Trusted only by the ebs-csi-controller-sa service account in kube-system,
# via the cluster's OIDC provider (no other pod can assume this role).

resource "aws_iam_role" "ebs_csi_driver" {
  name = "gafar.eks.ebs-csi-driver.role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRoleWithWebIdentity"
        Effect = "Allow"
        Principal = {
          Federated = aws_iam_openid_connect_provider.vuln_cluster.arn
        }
        Condition = {
          StringEquals = {
            "${replace(aws_iam_openid_connect_provider.vuln_cluster.url, "https://", "")}:sub" = "system:serviceaccount:kube-system:ebs-csi-controller-sa"
            "${replace(aws_iam_openid_connect_provider.vuln_cluster.url, "https://", "")}:aud" = "sts.amazonaws.com"
           
           }
        }
       }
    ]
  })

  tags = {
    Name = "vuln-cluster-ebs-csi-driver"
  }
}

resource "aws_iam_role_policy_attachment" "ebs_csi_driver" {
  role = aws_iam_role.ebs_csi_driver.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"
}
