resource "aws_ec2_instance_connect_endpoint" "wiz_k8_connect" {
  subnet_id          = aws_subnet.private_a.id
  security_group_ids = [aws_security_group.k8s_sg.id]

  preserve_client_ip = false

  tags = {
    Name        = "wiz-k8-connect-endpoint"
    Environment = "Wiz-Technical-Exercise"
  }
}
