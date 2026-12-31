# SSL Certificate
resource "aws_acm_certificate" "ssl_certificate" {
  #provider = aws.acm_provider
  domain_name = var.domain_name
  subject_alternative_names = ["*.${var.domain_name}"]
  #validation_method = "EMAIL"
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }
}

##these below resources can be required when you using route53 for dns zone and validating the certificate by creating the cname records automatically, 
##but as our dnz zone is hosted in root account and we can not create the hosted zone in every account, so we have to manually create the cname records for certificate to be validated
#resource "null_resource" "delay" {
#  provisioner "local-exec" {
#    command = "sleep 120"
#    #interpreter = ["/bin/bash", "-Command"]
#  }
#  triggers = {
#    "after" = "${aws_acm_certificate.ssl_certificate.id}"
#  }
#}

## Uncomment the validation_record_fqdns line if you do DNS validation instead of Email.
#resource "aws_acm_certificate_validation" "cert_validation" {
#  #provider = aws.acm_provider
#  depends_on    = ["null_resource.delay"]
#  certificate_arn = aws_acm_certificate.ssl_certificate.arn
#  validation_record_fqdns = [aws_route53_record.cert_validation.fqdn]
#}