resource "aws_acm_certificate" "app" {
  domain_name       = aws_route53_zone.main.name
  validation_method = "DNS"

  # 証明書を作り直すとき、ALBが使用中の証明書を先に消さないようにする
  lifecycle {
    create_before_destroy = true
  }
}

# ドメインの所有者であることを、ACMが指定したCNAMEレコードで証明する
resource "aws_route53_record" "certificate_validation" {
  for_each = {
    for option in aws_acm_certificate.app.domain_validation_options : option.domain_name => option
  }

  zone_id = aws_route53_zone.main.zone_id
  name    = each.value.resource_record_name
  type    = each.value.resource_record_type
  records = [each.value.resource_record_value]
  ttl     = 300
}

# AWSのresourceは作らず、証明書が発行されるまで待つ
resource "aws_acm_certificate_validation" "app" {
  certificate_arn         = aws_acm_certificate.app.arn
  validation_record_fqdns = [for record in aws_route53_record.certificate_validation : record.fqdn]
}
