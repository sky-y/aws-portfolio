output "app_instance_id" {
  description = "Session Managerでの接続や、EC2の起動・停止に使うinstance ID"
  value       = aws_instance.app.id
}
