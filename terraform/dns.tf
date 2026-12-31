# solarsolfa.net のDNSはXServer Domainで管理し、このサブドメインだけをRoute 53に委任する。
# 作り直すとname serverが変わり、XServer Domain側のNSレコードも登録し直しになる
resource "aws_route53_zone" "main" {
  name = "aws-portfolio.solarsolfa.net"
}

# ALBのIPアドレスは変わるため、AliasレコードでALB自体を指す
resource "aws_route53_record" "app" {
  count = var.enable_alb ? 1 : 0

  zone_id = aws_route53_zone.main.zone_id
  name    = aws_route53_zone.main.name
  type    = "A"

  alias {
    name                   = aws_lb.main[0].dns_name
    zone_id                = aws_lb.main[0].zone_id
    evaluate_target_health = false
  }
}
