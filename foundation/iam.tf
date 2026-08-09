
#creates cnapp-admin
resource "aws_iam_user" "cnapp_admin" {
  name = "cnapp-admin"

  tags = {
    tag-key = "cnapp-eks"
  }

}
#creates cnapp-admins group
resource "aws_iam_group" "cnapp_admins" {
  name = "cnapp-admins"
}
#puts the user inside the group.
resource "aws_iam_group_membership" "cnapp_admins" {
  name  = "cnapp-admins-membership"
  group = aws_iam_group.cnapp_admins.name
  users = [aws_iam_user.cnapp_admin.name]
}
#attaches AdministratorAccess to the group
resource "aws_iam_group_policy_attachment" "admin_access" {
  group      = aws_iam_group.cnapp_admins.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"

}
#enables console login for the user
resource "aws_iam_user_login_profile" "cnapp_admin" {
  user                    = aws_iam_user.cnapp_admin.name
  password_reset_required = true

}
#/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-

# assumed by cnapp-admin for admin operations
resource "aws_iam_role" "cnapp_eks_admin_role" {
  name = "cnapp-eks-admin-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${var.account_id}:user/cnapp-admin"
        }
      }
    ]
  })

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_iam_role_policy_attachment" "eks_admin_policy" {
  role       = aws_iam_role.cnapp_eks_admin_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}

# assumed by the EKS control plane
resource "aws_iam_role" "cnapp_eks_cluster_role" {
  name = "cnapp-eks-cluster-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "eks.amazonaws.com"
        }
      }
    ]
  })

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_iam_role_policy_attachment" "eks_cluster_policy" {
  role       = aws_iam_role.cnapp_eks_cluster_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}

# assumed by EC2 worker nodes
resource "aws_iam_role" "cnapp_eks_node_role" {
  name = "cnapp-eks-node-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_iam_role_policy_attachment" "node_worker_policy" {
  role       = aws_iam_role.cnapp_eks_node_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
}

resource "aws_iam_role_policy_attachment" "node_cni_policy" {
  role       = aws_iam_role.cnapp_eks_node_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
}

resource "aws_iam_role_policy_attachment" "node_ecr_policy" {
  role       = aws_iam_role.cnapp_eks_node_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}

#/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-

resource "aws_iam_role" "cnapp_terraform_role" {
  name = "cnapp-terraform-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${var.account_id}:user/cnapp-admin"
        }
      }
    ]
  })

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_iam_role_policy_attachment" "terraform_policy" {
  role       = aws_iam_role.cnapp_terraform_role.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}
#/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-/-
