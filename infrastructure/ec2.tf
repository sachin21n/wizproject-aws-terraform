# Kubernetes EC2 Instance
resource "aws_instance" "k8_node" {
  ami                         = "ami-06244bfa503d00e42"
  instance_type               = "t2.2xlarge"
  subnet_id                   = aws_subnet.private_a.id
  vpc_security_group_ids      = [aws_security_group.k8s_sg.id]
  associate_public_ip_address = false

  key_name = "wiz-terraform-key"

  ebs_optimized = false
  monitoring    = false

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  root_block_device {
    volume_size = 100
    volume_type = "gp3"
  }

  tags = {
    Name = "wiz-k8-node1"
  }
}

# MongoDB EC2 Instance
resource "aws_instance" "database" {
  ami                         = "ami-00e5edbec5592db7b"
  instance_type               = "t2.xlarge"
  subnet_id                   = aws_subnet.public_a.id
  vpc_security_group_ids      = [aws_security_group.db_sg.id]
  associate_public_ip_address = true

  key_name = "wiz-terraform-key"

  iam_instance_profile = aws_iam_instance_profile.mongodb_backup_profile.name

  depends_on = [
    aws_iam_role_policy_attachment.mongodb_s3_full_access,
    aws_iam_role_policy_attachment.mongodb_ec2_full_access
  ]

  ebs_optimized = false
  monitoring    = false

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "optional"
  }

  root_block_device {
    volume_size = 50
    volume_type = "gp2"
  }

  tags = {
    Name = "Database"
  }
}
