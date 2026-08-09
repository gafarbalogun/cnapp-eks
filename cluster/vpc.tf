

resource "aws_vpc" "cnapp_vpc" {
  cidr_block           = "10.0.0.0/16"
  instance_tenancy     = "default"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "cnapp-vpc"
  }
}

# --- Subnets ---

resource "aws_subnet" "cnapp_public_subnet_a" {
  vpc_id            = aws_vpc.cnapp_vpc.id
  cidr_block        = "10.0.1.0/24"
  availability_zone = "us-east-1a"
  tags = {
    Name                                  = "cnapp-public-subnet-1"
    "kubernetes.io/cluster/cnapp-cluster" = "shared"
    "kubernetes.io/role/elb"              = "1"
  }
}

resource "aws_subnet" "cnapp_private_subnet_a" {
  vpc_id            = aws_vpc.cnapp_vpc.id
  cidr_block        = "10.0.10.0/24"
  availability_zone = "us-east-1a"
  tags = {
    Name                                  = "cnapp-private-subnet-1"
    "kubernetes.io/cluster/cnapp-cluster" = "shared"
    "kubernetes.io/role/internal-elb"     = "1"
  }
}

resource "aws_subnet" "cnapp_public_subnet_b" {
  vpc_id            = aws_vpc.cnapp_vpc.id
  cidr_block        = "10.0.2.0/24"
  availability_zone = "us-east-1b"
  tags = {
    Name                                  = "cnapp-public-subnet-2"
    "kubernetes.io/cluster/cnapp-cluster" = "shared"
    "kubernetes.io/role/elb"              = "1"
  }
}

resource "aws_subnet" "cnapp_private_subnet_b" {
  vpc_id            = aws_vpc.cnapp_vpc.id
  cidr_block        = "10.0.11.0/24"
  availability_zone = "us-east-1b"
  tags = {
    Name                                  = "cnapp-private-subnet-2"
    "kubernetes.io/cluster/cnapp-cluster" = "shared"
    "kubernetes.io/role/internal-elb"     = "1"
  }
}

# --- Internet Gateway ---

resource "aws_internet_gateway" "cnapp_igw" {
  vpc_id = aws_vpc.cnapp_vpc.id
  tags = {
    Name = "cnapp-igw"
  }
}

# --- Public Route Tables ---

resource "aws_route_table" "cnapp_public_rt_a" {
  vpc_id = aws_vpc.cnapp_vpc.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.cnapp_igw.id
  }
  tags = {
    Name = "cnapp-public-rt-a"
  }
}

resource "aws_route_table" "cnapp_public_rt_b" {
  vpc_id = aws_vpc.cnapp_vpc.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.cnapp_igw.id
  }
  tags = {
    Name = "cnapp-public-rt-b"
  }
}

resource "aws_route_table_association" "cnapp_public_rta_a" {
  subnet_id      = aws_subnet.cnapp_public_subnet_a.id
  route_table_id = aws_route_table.cnapp_public_rt_a.id
}

resource "aws_route_table_association" "cnapp_public_rta_b" {
  subnet_id      = aws_subnet.cnapp_public_subnet_b.id
  route_table_id = aws_route_table.cnapp_public_rt_b.id
}

# --- NAT Gateway ---

resource "aws_eip" "cnapp_eip" {
  domain = "vpc"
  tags = {
    Name = "cnapp-eip"
  }
}

resource "aws_nat_gateway" "cnapp_nat_gw" {
  allocation_id = aws_eip.cnapp_eip.id
  subnet_id     = aws_subnet.cnapp_public_subnet_a.id
  depends_on    = [aws_internet_gateway.cnapp_igw]
  tags = {
    Name = "cnapp-nat-gw"
  }
}

# --- Private Route Tables ---

resource "aws_route_table" "cnapp_private_rt_a" {
  vpc_id = aws_vpc.cnapp_vpc.id
  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.cnapp_nat_gw.id
  }
  tags = {
    Name = "cnapp-private-rt-a"
  }
}

resource "aws_route_table" "cnapp_private_rt_b" {
  vpc_id = aws_vpc.cnapp_vpc.id
  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.cnapp_nat_gw.id
  }
  tags = {
    Name = "cnapp-private-rt-b"
  }
}

resource "aws_route_table_association" "cnapp_private_rta_a" {
  subnet_id      = aws_subnet.cnapp_private_subnet_a.id
  route_table_id = aws_route_table.cnapp_private_rt_a.id
}

resource "aws_route_table_association" "cnapp_private_rta_b" {
  subnet_id      = aws_subnet.cnapp_private_subnet_b.id
  route_table_id = aws_route_table.cnapp_private_rt_b.id
}

# --- VPC Endpoint S3 ---

resource "aws_vpc_endpoint" "cnapp_s3_endpoint" {
  vpc_id            = aws_vpc.cnapp_vpc.id
  service_name      = "com.amazonaws.us-east-1.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.cnapp_private_rt_a.id, aws_route_table.cnapp_private_rt_b.id]
  tags = {
    Name = "cnapp-s3-endpoint"
  }
}

# --- VPC Endpoint ECR API ---

resource "aws_vpc_endpoint" "cnapp_ecr_api_endpoint" {
  vpc_id              = aws_vpc.cnapp_vpc.id
  service_name        = "com.amazonaws.us-east-1.ecr.api"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  security_group_ids  = [aws_security_group.cnapp_ecr_sg.id]
  subnet_ids          = [aws_subnet.cnapp_private_subnet_a.id, aws_subnet.cnapp_private_subnet_b.id]
  tags = {
    Name = "cnapp-ecr-api-endpoint"
  }
}

# --- VPC Endpoint ECR DKR ---

resource "aws_vpc_endpoint" "cnapp_ecr_dkr_endpoint" {
  vpc_id              = aws_vpc.cnapp_vpc.id
  service_name        = "com.amazonaws.us-east-1.ecr.dkr"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  security_group_ids  = [aws_security_group.cnapp_ecr_sg.id]
  subnet_ids          = [aws_subnet.cnapp_private_subnet_a.id, aws_subnet.cnapp_private_subnet_b.id]
  tags = {
    Name = "cnapp-ecr-dkr-endpoint"
  }
}