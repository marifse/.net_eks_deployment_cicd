# Push your public key to key pair
resource "aws_key_pair" "webapp-key" {
  key_name      = "webapp-key"
  public_key    = "${file(var.PUBLIC_KEY)}"
}

## Create EC2 instance
resource "aws_instance" "bastion-ec2" {
  ami           = "${var.BASTION_AMI_ID}"
  instance_type = "${var.BASTION_INSTANCE_TYPE}"
  key_name      = "webapp-key"
  vpc_security_group_ids      = [aws_security_group.ssh-sg.id]
  subnet_id                   = aws_subnet.public[1].id
  iam_instance_profile = aws_iam_instance_profile.iam-profile-ssm-s3.name 
  tags = {
    Name        = "${var.PROJECT_TAG}-bastion-instance"
  }
 user_data_base64 = base64encode(file("scripts/provision-bastion.sh"))

    root_block_device {
    volume_size           = "30"
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }
}