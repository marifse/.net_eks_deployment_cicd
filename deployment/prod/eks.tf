# EKS Cluster
resource "aws_eks_cluster" "eks_cluster" {
  name     = "${var.PROJECT_TAG}-cluster-${var.ENV_TAG}"
  role_arn = aws_iam_role.cluster.arn
  enabled_cluster_log_types = ["api", "audit", "authenticator", "controllerManager", "scheduler"]
  version  = var.CLUSTER_VER

  vpc_config {
    security_group_ids    = [aws_security_group.eks_cluster.id, aws_security_group.eks_nodes.id]
    subnet_ids              = flatten([aws_subnet.public[*].id, aws_subnet.private[*].id])
    endpoint_private_access = true
    endpoint_public_access  = true
    public_access_cidrs     = ["0.0.0.0/0"]
  }

  #tags = merge(
  #  var.tags
  #)

  depends_on = [
    aws_iam_role_policy_attachment.cluster_AmazonEKSClusterPolicy
  ]
}

#adding addons to the eks cluster
resource "aws_eks_addon" "addon-ebs-csi" {
  cluster_name = aws_eks_cluster.eks_cluster.name
  addon_name   = "aws-ebs-csi-driver"
}
resource "aws_eks_addon" "addon-vpc-cni" {
  cluster_name = aws_eks_cluster.eks_cluster.name
  addon_name   = "vpc-cni"
}
resource "aws_eks_addon" "addon-vpc-coredns" {
  cluster_name = aws_eks_cluster.eks_cluster.name
  addon_name   = "coredns"
}
resource "aws_eks_addon" "addon-kube-proxy" {
  cluster_name = aws_eks_cluster.eks_cluster.name
  addon_name   = "kube-proxy"
}

# EKS Node Groups
resource "aws_eks_node_group" "eks_nodegroup" {
  cluster_name    = aws_eks_cluster.eks_cluster.name
  node_group_name = "${var.PROJECT_TAG}-nodegroup-${var.ENV_TAG}"
  node_role_arn   = aws_iam_role.node.arn
  subnet_ids      = aws_subnet.private[*].id

  ami_type       = var.AMI_TYPE_NODEGROUP # AL2_x86_64, AL2_x86_64_GPU, AL2_ARM_64, CUSTOM
  capacity_type  = var.CAPCITY_TYPE_NODEGROUP  # ON_DEMAND, SPOT
  #disk_size      = var.DISK_SIZE_NODEGROUP
  #instance_types = [var.INSTANCE_TYPE_NODEGROUP]

  labels = {
      env = "prod"
    }

  scaling_config {
    desired_size = var.DES_SIZE_NODEGROUP
    max_size     = var.MAX_SIZE_NODEGROUP
    min_size     = var.MIN_SIZE_NODEGROUP
  }
  launch_template {
    name = aws_launch_template.default.name
    version = aws_launch_template.default.latest_version
  }
  #tags = merge(
  #  var.tags
  #)

  depends_on = [
    aws_eks_cluster.eks_cluster,
    aws_iam_role_policy_attachment.node_AmazonEKSWorkerNodePolicy,
    aws_iam_role_policy_attachment.node_AmazonEKS_CNI_Policy,
    aws_iam_role_policy_attachment.node_AmazonEC2ContainerRegistryReadOnly,
  ]
}
