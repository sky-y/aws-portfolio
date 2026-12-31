# Single-AZでも、RDSは2つ以上のAZのSubnetを必要とする
resource "aws_db_subnet_group" "main" {
  name       = "aws-portfolio"
  subnet_ids = [aws_subnet.this["db_a"].id, aws_subnet.this["db_c"].id]
}

resource "aws_db_instance" "main" {
  identifier     = "aws-portfolio"
  engine         = "mysql"
  engine_version = "8.4"
  instance_class = "db.t4g.micro"

  storage_type      = "gp3"
  allocated_storage = 20
  storage_encrypted = true

  db_name  = "app_production"
  username = "admin"
  # passwordはRDSが生成し、Secrets Managerに保存する。Terraform stateには残らない
  manage_master_user_password = true

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.db.id]
  publicly_accessible    = false

  # EC2と同じAZに置き、AZ間の通信を避ける
  multi_az          = false
  availability_zone = aws_subnet.this["db_a"].availability_zone

  backup_retention_period = 1

  # 学習用に作り直しやすくする。削除するとデータは復元できない
  skip_final_snapshot = true
  deletion_protection = false
}
