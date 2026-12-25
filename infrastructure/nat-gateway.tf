
# Elastic IP for Regional NAT Gateway
resource "aws_eip" "nat_eip" {
  domain = "vpc"

  tags = {
    Name = "wiz-exercise-nat-eip"
  }
}

# Regional NAT Gateway
resource "aws_nat_gateway" "wiz_nat" {
  vpc_id            = aws_vpc.wiz_vpc.id
  connectivity_type = "public"
  availability_mode = "regional"

  availability_zone_address {
    availability_zone = "ap-southeast-1a"
    allocation_ids    = [aws_eip.nat_eip.id]
  }

  tags = {
    Name = "wiz-exercise-nat"
  }

  depends_on = [
    aws_internet_gateway.wiz_igw
  ]
}
