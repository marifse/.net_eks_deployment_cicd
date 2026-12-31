
resource "aws_launch_template" "default" {
  name = "${var.PROJECT_TAG}-eks-launch-template-${var.ENV_TAG}"

  vpc_security_group_ids = [aws_security_group.eks_cluster.id, aws_security_group.eks_nodes.id]

  block_device_mappings {
    device_name = "/dev/xvda"

    ebs {
      volume_size           = var.DISK_SIZE_NODEGROUP
      volume_type           = "gp3"
      delete_on_termination = true
      encrypted             = true

      # Enable this if you want to encrypt your node root volumes with a KMS/CMK. encryption of PVCs is handled via k8s StorageClass tho
      # you also need to attach data.aws_iam_policy_document.ebs_decryption.json from the disk_encryption_policy.tf to the KMS/CMK key then !!
      # kms_key_id            = var.kms_key_arn
    }
  }
  #image_id      = var.IMAGE_ID
  instance_type = var.INSTANCE_TYPE_NODEGROUP
  monitoring {
    enabled = true
  }

  #network_interfaces {
  #  associate_public_ip_address = false
  #  delete_on_termination       = true
  #  security_groups             = [aws_security_group.eks_nodes.id]
  #}

  # user_data = base64encode(
  #   data.template_file.launch_template_userdata.rendered,
  # )

  # Supplying custom tags to EKS instances is another use-case for LaunchTemplates
  tag_specifications {
    resource_type = "instance"

    tags = {
      CustomTag = "${var.PROJECT_TAG}-EKS-Instance-${var.ENV_TAG}"
    }
  }

  # Supplying custom tags to EKS instances root volumes is another use-case for LaunchTemplates. (doesnt add tags to dynamically provisioned volumes via PVC)
  tag_specifications {
    resource_type = "volume"

    tags = {
      CustomTag = "${var.PROJECT_TAG}-EKS-Volume-${var.ENV_TAG}"
    }
  }

  # Supplying custom tags to EKS instances ENI's is another use-case for LaunchTemplates
  tag_specifications {
    resource_type = "network-interface"

    tags = {
      CustomTag = "${var.PROJECT_TAG}-EKS-Interface-${var.ENV_TAG}"
    }
  }

  # Tag the LT itself
  tags = {
    CustomTag = "Launch template custom tag"
  }

  lifecycle {
    create_before_destroy = true
  }
}