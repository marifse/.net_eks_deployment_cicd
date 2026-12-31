resource "aws_cloudfront_origin_access_identity" "oai" {
  comment = "fe-${var.ENV_TAG}.${var.domain_name}"
}

resource "aws_cloudfront_distribution" "s3_distribution" {
  origin {
    domain_name = aws_s3_bucket.bucket1.bucket_regional_domain_name
    origin_id   = "s3-.${var.web_bucket_name}-${var.ENV_TAG}"
    s3_origin_config {
      origin_access_identity = aws_cloudfront_origin_access_identity.oai.cloudfront_access_identity_path
    }
          
  }

  enabled             = true
  is_ipv6_enabled     = true
  #comment             = "my-cloudfront"
  default_root_object = "index.html"

  # Configure logging here if required 	
  #logging_config {
  #  include_cookies = false
  #  bucket          = "mylogs.s3.amazonaws.com"
  #  prefix          = "myprefix"
  #}

  # If you have domain configured use it here 
  aliases = ["fe.${var.domain_name}"]
  
  custom_error_response {
    error_caching_min_ttl = 0
    error_code = 404
    response_code = 200
    response_page_path = "/404.html"
  }
  
  default_cache_behavior {
    allowed_methods  = ["DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT"]
    cached_methods   = ["GET", "HEAD"]
    target_origin_id = "s3-.${var.web_bucket_name}-${var.ENV_TAG}"

    forwarded_values {
      query_string = false

      cookies {
        forward = "none"
      }
    }

    viewer_protocol_policy = "redirect-to-https"
    min_ttl                = 0
    default_ttl            = 3600
    max_ttl                = 86400
    compress               = true
  }

  

  #price_class = "PriceClass_200"

  restrictions {
    geo_restriction {
      restriction_type = "none"
      #restriction_type = "whitelist"
      #locations        = ["US", "CA", "GB", "DE", "IN", "IR"]
    }
  }
  tags = {
    Environment = "development"
    Name        = "my-tag"
  }

  viewer_certificate {
    acm_certificate_arn = "${aws_acm_certificate.ssl_certificate.arn}"
    ssl_support_method = "sni-only"
    minimum_protocol_version = "TLSv1.1_2016"
    #cloudfront_default_certificate = true
  }
 depends_on = [aws_acm_certificate.ssl_certificate]
}