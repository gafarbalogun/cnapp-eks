# --- ECR Endpoints SG ---

resource "aws_security_group" "cnapp_ecr_sg" {
  name        = "cnapp-ecr-sg"
  description = "Allow HTTPS inbound traffic for ECR endpoints"
  vpc_id      = aws_vpc.cnapp_vpc.id

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "cnapp-ecr-sg"
  }
}

# --- Control Plane SG ---

resource "aws_security_group" "cnapp_controlplane_sg" {
  name        = "cnapp-controlplane-sg"
  description = "EKS control plane security group"
  vpc_id      = aws_vpc.cnapp_vpc.id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "cnapp-controlplane-sg"
  }
}

# --- Node SG ---

resource "aws_security_group" "cnapp_node_sg" {
  name        = "cnapp-node-sg"
  description = "EKS worker node security group"
  vpc_id      = aws_vpc.cnapp_vpc.id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "cnapp-node-sg"
  }
}

# --- Cross-referencing rules (added after both SGs exist) ---

# Control plane: allow 443 from nodes
resource "aws_security_group_rule" "controlplane_ingress_from_nodes" {
  type                     = "ingress"
  from_port                = 443
  to_port                  = 443
  protocol                 = "tcp"
  security_group_id        = aws_security_group.cnapp_controlplane_sg.id
  source_security_group_id = aws_security_group.cnapp_node_sg.id
  description              = "Allow HTTPS from node SG"
}

# Nodes: allow 443 from control plane
resource "aws_security_group_rule" "node_ingress_443_from_controlplane" {
  type                     = "ingress"
  from_port                = 443
  to_port                  = 443
  protocol                 = "tcp"
  security_group_id        = aws_security_group.cnapp_node_sg.id
  source_security_group_id = aws_security_group.cnapp_controlplane_sg.id
  description              = "Allow HTTPS from control plane SG"
}

# Nodes: allow 10250 from control plane
resource "aws_security_group_rule" "node_ingress_10250_from_controlplane" {
  type                     = "ingress"
  from_port                = 10250
  to_port                  = 10250
  protocol                 = "tcp"
  security_group_id        = aws_security_group.cnapp_node_sg.id
  source_security_group_id = aws_security_group.cnapp_controlplane_sg.id
  description              = "Allow kubelet from control plane SG"
}

# Nodes: allow all traffic between nodes
resource "aws_security_group_rule" "node_ingress_self" {
  type              = "ingress"
  from_port         = 0
  to_port           = 0
  protocol          = "-1"
  security_group_id = aws_security_group.cnapp_node_sg.id
  self              = true
  description       = "Allow all traffic between nodes"
}
