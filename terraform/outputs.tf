output "app_instance_id" {
  description = "Session Managerでの接続や、EC2の起動・停止に使うinstance ID"
  value       = aws_instance.app.id
}

output "name_servers" {
  description = "XServer Domainで、サブドメインのNSレコードに登録するname server"
  value       = aws_route53_zone.main.name_servers
}

output "db_endpoint" {
  description = "RailsのDB_HOSTに指定する、RDSのホスト名"
  value       = aws_db_instance.main.address
}
