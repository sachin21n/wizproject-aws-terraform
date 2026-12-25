
resource "aws_internet_gateway" "wiz_igw" {
  vpc_id = aws_vpc.wiz_vpc.id

  tags = {
    Name = "wiz-exercise-igw"
  }
}
