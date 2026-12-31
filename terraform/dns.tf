# solarsolfa.net のDNSはXServer Domainで管理し、このサブドメインだけをRoute 53に委任する。
# 作り直すとname serverが変わり、XServer Domain側のNSレコードも登録し直しになる
resource "aws_route53_zone" "main" {
  name = "aws-portfolio.solarsolfa.net"
}
