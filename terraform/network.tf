# 構成図: docs/architecture/aws-architecture.png

locals {
  subnets = {
    public_a = { cidr = "10.0.1.0/24", az = "ap-northeast-1a", tier = "public" }
    public_c = { cidr = "10.0.2.0/24", az = "ap-northeast-1c", tier = "public" }
    app_a    = { cidr = "10.0.11.0/24", az = "ap-northeast-1a", tier = "app" }
    app_c    = { cidr = "10.0.12.0/24", az = "ap-northeast-1c", tier = "app" }
    db_a     = { cidr = "10.0.21.0/24", az = "ap-northeast-1a", tier = "db" }
    db_c     = { cidr = "10.0.22.0/24", az = "ap-northeast-1c", tier = "db" }
  }
}

resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = false

  tags = {
    Name = "aws-portfolio"
  }
}

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "aws-portfolio"
  }
}

resource "aws_subnet" "this" {
  for_each = local.subnets

  vpc_id            = aws_vpc.main.id
  cidr_block        = each.value.cidr
  availability_zone = each.value.az

  tags = {
    Name = each.key
  }
}

resource "aws_route_table" "this" {
  for_each = toset(["public", "app", "db"])

  vpc_id = aws_vpc.main.id

  tags = {
    Name = each.key
  }
}

resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.this["public"].id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.main.id
}

resource "aws_route_table_association" "this" {
  for_each = local.subnets

  subnet_id      = aws_subnet.this[each.key].id
  route_table_id = aws_route_table.this[each.value.tier].id
}
