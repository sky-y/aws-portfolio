# EC2で作業するときだけ作成する（docs/adr/0001-ec2-management-access-without-permanent-nat.md）
#   作成: terraform apply -var enable_nat=true
#   削除: terraform apply

resource "aws_eip" "nat" {
  count = var.enable_nat ? 1 : 0

  domain = "vpc"

  tags = {
    Name = "aws-portfolio-nat"
  }
}

resource "aws_nat_gateway" "main" {
  count = var.enable_nat ? 1 : 0

  allocation_id = aws_eip.nat[0].id
  subnet_id     = aws_subnet.this["public_a"].id

  tags = {
    Name = "aws-portfolio"
  }

  # NAT GatewayはInternet Gatewayを経由して通信するため、先に作成しておく
  depends_on = [aws_internet_gateway.main]
}

resource "aws_route" "app_nat" {
  count = var.enable_nat ? 1 : 0

  route_table_id         = aws_route_table.this["app"].id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.main[0].id
}
