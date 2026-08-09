

resource "aws_vpc" "vuln_vpc" {
  cidr_block           = "10.0.0.0/16"
  instance_tenancy     = "default"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "vuln-vpc"
  }
}

# --- Subnets ---

resource "aws_subnet" "vuln_public_subnet_a" {
  vpc_id            = aws_vpc.vuln_vpc.id
  cidr_block        = "10.0.1.0/24"
  availability_zone = "us-east-2a"
  tags = {
    Name                                 = "vuln-public-subnet-1"
    "kubernetes.io/cluster/vuln_cluster" = "shared"
    "kubernetes.io/role/elb"             = "1"
  }
}

resource "aws_subnet" "vuln_private_subnet_a" {
  vpc_id            = aws_vpc.vuln_vpc.id
  cidr_block        = "10.0.10.0/24"
  availability_zone = "us-east-2a"
  tags = {
    Name                                 = "vuln-private-subnet-1"
    "kubernetes.io/cluster/vuln_cluster" = "shared"
    "kubernetes.io/role/internal-elb"    = "1"
  }
}

resource "aws_subnet" "vuln_public_subnet_b" {
  vpc_id            = aws_vpc.vuln_vpc.id
  cidr_block        = "10.0.2.0/24"
  availability_zone = "us-east-2b"
  tags = {
    Name                                 = "vuln-public-subnet-2"
    "kubernetes.io/cluster/vuln_cluster" = "shared"
    "kubernetes.io/role/elb"             = "1"
  }
}

resource "aws_subnet" "vuln_private_subnet_b" {
  vpc_id            = aws_vpc.vuln_vpc.id
  cidr_block        = "10.0.11.0/24"
  availability_zone = "us-east-2b"
  tags = {
    Name                                 = "vuln-private-subnet-2"
    "kubernetes.io/cluster/vuln_cluster" = "shared"
    "kubernetes.io/role/internal-elb"    = "1"
  }
}

# --- Internet Gateway ---

resource "aws_internet_gateway" "vuln_igw" {
  vpc_id = aws_vpc.vuln_vpc.id
  tags = {
    Name = "vuln-igw"
  }
}

# --- Public Route Tables ---

resource "aws_route_table" "vuln_public_rt_a" {
  vpc_id = aws_vpc.vuln_vpc.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.vuln_igw.id
  }
  tags = {
    Name = "vuln-public-rt-a"
  }
}

resource "aws_route_table" "vuln_public_rt_b" {
  vpc_id = aws_vpc.vuln_vpc.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.vuln_igw.id
  }
  tags = {
    Name = "vuln-public-rt-b"
  }
}

resource "aws_route_table_association" "vuln_public_rta_a" {
  subnet_id      = aws_subnet.vuln_public_subnet_a.id
  route_table_id = aws_route_table.vuln_public_rt_a.id
}

resource "aws_route_table_association" "vuln_public_rta_b" {
  subnet_id      = aws_subnet.vuln_public_subnet_b.id
  route_table_id = aws_route_table.vuln_public_rt_b.id
}

# --- NAT Gateway ---

resource "aws_eip" "vuln_eip" {
  domain = "vpc"
  tags = {
    Name = "vuln-eip"
  }
}

resource "aws_nat_gateway" "vuln_nat_gw" {
  allocation_id = aws_eip.vuln_eip.id
  subnet_id     = aws_subnet.vuln_public_subnet_a.id
  depends_on    = [aws_internet_gateway.vuln_igw]
  tags = {
    Name = "vuln-nat-gw"
  }
}

# --- Private Route Tables ---

resource "aws_route_table" "vuln_private_rt_a" {
  vpc_id = aws_vpc.vuln_vpc.id
  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.vuln_nat_gw.id
  }
  tags = {
    Name = "vuln-private-rt-a"
  }
}

resource "aws_route_table" "vuln_private_rt_b" {
  vpc_id = aws_vpc.vuln_vpc.id
  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.vuln_nat_gw.id
  }
  tags = {
    Name = "vuln-private-rt-b"
  }
}

resource "aws_route_table_association" "vuln_private_rta_a" {
  subnet_id      = aws_subnet.vuln_private_subnet_a.id
  route_table_id = aws_route_table.vuln_private_rt_a.id
}

resource "aws_route_table_association" "vuln_private_rta_b" {
  subnet_id      = aws_subnet.vuln_private_subnet_b.id
  route_table_id = aws_route_table.vuln_private_rt_b.id
}

# --- VPC Endpoint S3 ---

resource "aws_vpc_endpoint" "vuln_s3_endpoint" {
  vpc_id            = aws_vpc.vuln_vpc.id
  service_name      = "com.amazonaws.us-east-2.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.vuln_private_rt_a.id, aws_route_table.vuln_private_rt_b.id]
  tags = {
    Name = "vuln-s3-endpoint"
  }
}

# --- VPC Endpoint ECR API ---

resource "aws_vpc_endpoint" "vuln_ecr_api_endpoint" {
  vpc_id              = aws_vpc.vuln_vpc.id
  service_name        = "com.amazonaws.us-east-2.ecr.api"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  security_group_ids  = [aws_security_group.vuln_ecr_sg.id]
  subnet_ids          = [aws_subnet.vuln_private_subnet_a.id, aws_subnet.vuln_private_subnet_b.id]
  tags = {
    Name = "vuln-ecr-api-endpoint"
  }
}

# --- VPC Endpoint ECR DKR ---

resource "aws_vpc_endpoint" "vuln_ecr_dkr_endpoint" {
  vpc_id              = aws_vpc.vuln_vpc.id
  service_name        = "com.amazonaws.us-east-2.ecr.dkr"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  security_group_ids  = [aws_security_group.vuln_ecr_sg.id]
  subnet_ids          = [aws_subnet.vuln_private_subnet_a.id, aws_subnet.vuln_private_subnet_b.id]
  tags = {
    Name = "vuln-ecr-dkr-endpoint"
  }
}
