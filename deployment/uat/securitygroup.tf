# Security group for public subnet resources
resource "aws_security_group" "public_sg" {
  name   =  "${var.PROJECT_TAG}-eks-public-sg-${var.ENV_TAG}"
  vpc_id = aws_vpc.vpc.id
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    from_port       = 443
    to_port         = 443
    protocol        = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    #security_groups = ["${aws_security_group.ssh-sg.id}"]
  }
  ingress {
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    #security_groups = ["${aws_security_group.ssh-sg.id}"]
  }
  tags = {
    Name = "${var.PROJECT_TAG}-public-sg-${var.ENV_TAG}"
  }
}

# Security group for data plane
resource "aws_security_group" "data_plane_sg" {
  name   =  "${var.PROJECT_TAG}-worker-sg-${var.ENV_TAG}"
  vpc_id = aws_vpc.vpc.id
  
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  #Allow nodes to communicate with each other
  ingress {
    from_port       = 0
    to_port         = 0
    protocol        = "-1"
    cidr_blocks       = flatten([cidrsubnet(var.VPC_CIDR_BLOCK, var.SUBNET_CIDR_BITS, 0), cidrsubnet(var.VPC_CIDR_BLOCK, var.SUBNET_CIDR_BITS, 1), cidrsubnet(var.VPC_CIDR_BLOCK, var.SUBNET_CIDR_BITS, 2), cidrsubnet(var.VPC_CIDR_BLOCK, var.SUBNET_CIDR_BITS, 3)])
  }
  #Allow worker Kubelets and pods to receive communication from the cluster control plane
  ingress {
    from_port       = 1025
    to_port         = 65535
    protocol        = "tcp"
    cidr_blocks     = flatten([cidrsubnet(var.VPC_CIDR_BLOCK, var.SUBNET_CIDR_BITS, 2), cidrsubnet(var.VPC_CIDR_BLOCK, var.SUBNET_CIDR_BITS, 3)])
  }
  tags = {
    Name = "${var.PROJECT_TAG}-worker-sg-${var.ENV_TAG}"
  }
}

# Security group for control plane
resource "aws_security_group" "control_plane_sg" {
  name   = "${var.PROJECT_TAG}-controlplane-sg-${var.ENV_TAG}"
  vpc_id = aws_vpc.vpc.id
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    from_port       = 0
    to_port         = 0
    protocol        = "-1"
    cidr_blocks       = flatten([cidrsubnet(var.VPC_CIDR_BLOCK, var.SUBNET_CIDR_BITS, 0), cidrsubnet(var.VPC_CIDR_BLOCK, var.SUBNET_CIDR_BITS, 1), cidrsubnet(var.VPC_CIDR_BLOCK, var.SUBNET_CIDR_BITS, 2), cidrsubnet(var.VPC_CIDR_BLOCK, var.SUBNET_CIDR_BITS, 3)])
  }
  tags = {
    Name = "${var.PROJECT_TAG}-controlplane-sg-${var.ENV_TAG}"
  }
}

# EKS Cluster Security Group
resource "aws_security_group" "eks_cluster" {
  name        = "${var.PROJECT_TAG}-eks-cluster-sg-${var.ENV_TAG}"
  description = "Cluster communication with worker nodes"
  vpc_id      = aws_vpc.vpc.id
  egress {
    from_port   = 1024
    to_port     = 65535
    protocol    = "tcp"
    #cidr_blocks = ["0.0.0.0/0"]
    security_groups = ["${aws_security_group.eks_nodes.id}"]
  }
  ingress {
    from_port       = 443
    to_port         = 443
    protocol        = "tcp"
    #cidr_blocks = ["0.0.0.0/0"]
    security_groups = ["${aws_security_group.eks_nodes.id}"]
  }
  ingress {
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    #cidr_blocks = ["0.0.0.0/0"]
    security_groups = ["${aws_security_group.eks_nodes.id}"]
  }

  tags = {
    Name = "${var.PROJECT_TAG}-eks-cluster-sg-${var.ENV_TAG}"
  }
}

# EKS Node Security Group
resource "aws_security_group" "eks_nodes" {
  name        = "${var.PROJECT_TAG}-node-sg-${var.ENV_TAG}"
  description = "Security group for all nodes in the cluster"
  vpc_id      = aws_vpc.vpc.id
  #depends_on = [aws_security_group.eks_cluster]
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    from_port       = 0
    to_port         = 0
    protocol        = "-1"
    self            = true
  }
  ingress {
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name      = "${var.PROJECT_TAG}-node-sg-${var.ENV_TAG}"
  }
}

resource "aws_security_group_rule" "nodes_inbound" {
  description              = "Allow worker Kubelets and pods to receive communication from the cluster control plane"
  from_port                = 1025
  protocol                 = "tcp"
  security_group_id        = aws_security_group.eks_nodes.id
  source_security_group_id = aws_security_group.eks_cluster.id
  to_port                  = 65535
  type                     = "ingress"
}


#Security Group for RDS DB Instance
resource "aws_security_group" "rds-sg" {
  vpc_id      = aws_vpc.vpc.id
  name        = "${var.PROJECT_TAG}-sg-rds-${var.ENV_TAG}"
  description = "security group for django RDS DB"
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    from_port   = 1433
    to_port     = 1433
    protocol    = "tcp"
    #security_groups = ["${aws_security_group.ssh-sg.id}"]     
    cidr_blocks = [var.RDS_CIDR_IN]                                         #uncomment this line if you want to allow access to db from everywhere, and comment above line then
  }
  tags = {
    Name = "${var.PROJECT_TAG}-rds-sg-${var.ENV_TAG}"
  }
}

#Security Group for SSH
resource "aws_security_group" "ssh-sg" {
  vpc_id      = aws_vpc.vpc.id
  name        = "${var.PROJECT_TAG}-ssh-sg-${var.ENV_TAG}"
  description = "security group for SSH access"
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    cidr_blocks = ["0.0.0.0/0"]  #change this to your specific computer ip from which you want to grant ssh access
  }
  tags = {
    Name = "${var.PROJECT_TAG}-ssh-sg-${var.ENV_TAG}"
  }
}