
# Kubernetes / Frontend Security Group
resource "aws_security_group" "k8s_sg" {
  name        = "wiz-k8s-node-sg"
  description = "Security group for self-managed Kubernetes VM"
  vpc_id      = aws_vpc.wiz_vpc.id

  tags = {
    Name = "Wiz front end SG"
  }
}

# Database Security Group
resource "aws_security_group" "db_sg" {
  name        = "wiz-db-sg"
  description = "wiz-db-sg"
  vpc_id      = aws_vpc.wiz_vpc.id

  tags = {
    Name = "wiz DB Sg"
  }
}

# Kubernetes SG Ingress Rules
resource "aws_vpc_security_group_ingress_rule" "k8s_http" {
  security_group_id = aws_security_group.k8s_sg.id
  cidr_ipv4         = "72.1.87.157/32"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  description       = "HTTP access"
}

resource "aws_vpc_security_group_ingress_rule" "k8s_admin" {
  security_group_id = aws_security_group.k8s_sg.id
  cidr_ipv4         = "69.48.236.106/32"
  ip_protocol       = "-1"
  description       = "Administrative access"
}

resource "aws_vpc_security_group_ingress_rule" "k8s_self" {
  security_group_id            = aws_security_group.k8s_sg.id
  referenced_security_group_id = aws_security_group.k8s_sg.id
  ip_protocol                  = "-1"
  description                  = "Kubernetes node communication"
}

resource "aws_vpc_security_group_ingress_rule" "k8s_from_db" {
  security_group_id            = aws_security_group.k8s_sg.id
  referenced_security_group_id = aws_security_group.db_sg.id
  ip_protocol                  = "-1"
  description                  = "Database security group communication"
}

# Database SG Ingress Rules
resource "aws_vpc_security_group_ingress_rule" "db_admin" {
  security_group_id = aws_security_group.db_sg.id
  cidr_ipv4         = "72.1.87.157/32"
  ip_protocol       = "-1"
  description       = "Administrative access"
}

resource "aws_vpc_security_group_ingress_rule" "db_mongodb" {
  security_group_id            = aws_security_group.db_sg.id
  referenced_security_group_id = aws_security_group.k8s_sg.id
  ip_protocol                  = "tcp"
  from_port                    = 27017
  to_port                      = 27017
  description                  = "MongoDB access from Kubernetes"
}

resource "aws_vpc_security_group_ingress_rule" "db_ssh" {
  security_group_id = aws_security_group.db_sg.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  description       = "SSH access"
}

# Outbound Rules
resource "aws_vpc_security_group_egress_rule" "k8s_outbound" {
  security_group_id = aws_security_group.k8s_sg.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_vpc_security_group_egress_rule" "db_outbound" {
  security_group_id = aws_security_group.db_sg.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}
