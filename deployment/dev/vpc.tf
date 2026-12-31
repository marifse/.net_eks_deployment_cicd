data "aws_availability_zones" "available" {}

# VPC Setup
resource "aws_vpc" "vpc" {
  cidr_block           = var.VPC_CIDR_BLOCK
  instance_tenancy     = "default"
  enable_dns_support   = "true"
  enable_dns_hostnames = "true"
  #enable_classiclink  = "false"
  tags = {
    Name = "${var.PROJECT_TAG}-vpc"
  }
}

# VPC Public Subnets
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.vpc.id
  count                   = var.AZ_COUNT
  cidr_block              = cidrsubnet(aws_vpc.vpc.cidr_block, 8, count.index*10)
  map_public_ip_on_launch = "true"
  availability_zone       = data.aws_availability_zones.available.names[count.index]
  tags = {
    Name = "${var.PROJECT_TAG}-subnet-public-${data.aws_availability_zones.available.names[count.index]}-${var.ENV_TAG}",
    "kubernetes.io/cluster/${var.PROJECT_TAG}-cluster-${var.ENV_TAG}" = "shared",
    "kubernetes.io/role/elb" = "1"
  }
}

# VPC Private Subnets
resource "aws_subnet" "private" {
  vpc_id            = aws_vpc.vpc.id
  count             = var.AZ_COUNT
  cidr_block        = cidrsubnet(aws_vpc.vpc.cidr_block, 8, (count.index*10) + 100)
  availability_zone = data.aws_availability_zones.available.names[count.index]
  tags = {
    Name = "${var.PROJECT_TAG}-subnet-private-${data.aws_availability_zones.available.names[count.index]}-${var.ENV_TAG}",
    "kubernetes.io/cluster/${var.PROJECT_TAG}-cluster-${var.ENV_TAG}" = "shared",
    "kubernetes.io/role/internal-elb" = "1"
  }
}

# Internet GW
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.vpc.id
  tags = {
    Name = "${var.PROJECT_TAG}-IGW"
  }
}

# NAT GW
resource "aws_nat_gateway" "ngw" {
  allocation_id = element(aws_eip.nat-eip.*.id, count.index)
  subnet_id     = element(aws_subnet.public.*.id, count.index)
  count         = var.AZ_COUNT
}

#Elastic IP for NAT
resource "aws_eip" "nat-eip" {
  count = var.AZ_COUNT
  tags = {
    Name = "${var.PROJECT_TAG}-nat-eip"
  }
}
#Elastic IP for Bastion
#resource "aws_eip" "bastion-eip" {
#  instance   = aws_instance.bastion-ec2.id
#  vpc = true
#  tags = {
#    Name = "${var.PROJECT_TAG}-bastion-eip"
#  }
#}

# Route Table for Public Subnets
resource "aws_route_table" "rt-public" {
  vpc_id = aws_vpc.vpc.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }
  tags = {
    Name = "${var.PROJECT_TAG}-public-rt"
  }
}
# Route Table for Private Subnets
resource "aws_route_table" "rt-private" {
  vpc_id = aws_vpc.vpc.id
  count  = var.AZ_COUNT
  tags = {
    Name = "${var.PROJECT_TAG}-${data.aws_availability_zones.available.names[count.index]}"
  }
}
#Route for Private Route Table
resource "aws_route" "private-route" {
  route_table_id         = element(aws_route_table.rt-private.*.id, count.index)
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = element(aws_nat_gateway.ngw.*.id, count.index)
  count                  = var.AZ_COUNT
  depends_on             = [aws_route_table.rt-private]
}

# Route Associations Public
resource "aws_route_table_association" "rta-public" {
  count          = length(aws_subnet.public)
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.rt-public.id
}
# Route Associations Private
resource "aws_route_table_association" "rta-private" {
  count          = var.AZ_COUNT
  subnet_id      = element(aws_subnet.private.*.id, count.index)
  route_table_id = element(aws_route_table.rt-private.*.id, count.index)
}