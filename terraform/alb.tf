# ALBは停止できないため、公開するときだけ作成する
#   作成: terraform apply -var enable_alb=true
#   削除: terraform apply
resource "aws_lb" "main" {
  count = var.enable_alb ? 1 : 0

  name               = "aws-portfolio"
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = [aws_subnet.this["public_a"].id, aws_subnet.this["public_c"].id]
}

resource "aws_lb_target_group" "app" {
  name     = "aws-portfolio-app"
  port     = 8080
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id

  health_check {
    path    = "/up"
    matcher = "200"
  }
}

resource "aws_lb_target_group_attachment" "app" {
  target_group_arn = aws_lb_target_group.app.arn
  target_id        = aws_instance.app.id
}

resource "aws_lb_listener" "https" {
  count = var.enable_alb ? 1 : 0

  load_balancer_arn = aws_lb.main[0].arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-Res-2021-06"
  # 発行が済んだ証明書を使うため、validationを経由して参照する
  certificate_arn = aws_acm_certificate_validation.app.certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }
}
