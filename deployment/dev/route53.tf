# creating DNS zone
resource "aws_route53_zone" "main" {
  name = var.domain_name
}

resource "aws_route53_record" "frontend" {
  zone_id = aws_route53_zone.main.zone_id
  name    = "fe.${var.domain_name}"
  type    = "A"
  alias {
    name = aws_cloudfront_distribution.s3_distribution.domain_name
    zone_id = aws_cloudfront_distribution.s3_distribution.hosted_zone_id
    evaluate_target_health = false
  }
}
resource "aws_route53_record" "rds-db" {
  zone_id = aws_route53_zone.main.zone_id
  name    = "database.${var.domain_name}" # Replace with your subdomain, Note: not valid with "apex" domains, e.g. example.com
  type    = "CNAME"
  ttl     = "60"
  records = [aws_db_instance.db_mssql.endpoint]
}
resource "aws_route53_record" "backend-api" {
  zone_id = aws_route53_zone.main.zone_id
  name    = "api.${var.domain_name}" # Replace with your subdomain, Note: not valid with "apex" domains, e.g. example.com
  type    = "CNAME"
  ttl     = "60"
  records = [aws_db_instance.db_mssql.endpoint]
}

#cretaing CName record for validating certificate
resource "aws_route53_record" "cert_validation" {
  allow_overwrite = true
  zone_id = aws_route53_zone.main.zone_id
  name = tolist(aws_acm_certificate.ssl_certificate.domain_validation_options)[0].resource_record_name
  type = tolist(aws_acm_certificate.ssl_certificate.domain_validation_options)[0].resource_record_type
  records = [tolist(aws_acm_certificate.ssl_certificate.domain_validation_options)[0].resource_record_value]
  ttl = "60"
}