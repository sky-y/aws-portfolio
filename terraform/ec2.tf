# Canonicalが公開している、Ubuntu 24.04 LTSの最新AMIのID
data "aws_ssm_parameter" "ubuntu_ami" {
  name = "/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
}

resource "aws_instance" "app" {
  ami                    = data.aws_ssm_parameter.ubuntu_ami.insecure_value
  instance_type          = "t3.small"
  subnet_id              = aws_subnet.this["app_a"].id
  vpc_security_group_ids = [aws_security_group.app.id]
  iam_instance_profile   = aws_iam_instance_profile.app.name

  # Instance Metadata Service v2（tokenが必須）だけを許可する
  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 20
    encrypted   = true
  }

  tags = {
    Name = "aws-portfolio-app"
  }

  # Railsは手動でinstallするため、新しいAMIが公開されてもEC2を作り直さない
  lifecycle {
    ignore_changes = [ami]
  }
}
