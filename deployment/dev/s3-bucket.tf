resource "aws_s3_bucket" "bucket1" {
  bucket = "${var.web_bucket_name}-frontend-${var.ENV_TAG}"
  acl = "private"
  versioning {
    enabled    = false
    mfa_delete = false
  }
  #website {
  #  index_document = "index.html"
  #  error_document = "index.html"
  #}
  provisioner "local-exec" {
        command = "export API_URL=https://api.'${var.domain_name}' && chmod +x ./scripts/frontend.sh && ./scripts/frontend.sh $API_URL"
      }
  tags = {
    Environment  = "development"
    Project      = "RBS"
  }
}
resource "aws_s3_bucket_public_access_block" "access-public-content" {
  bucket = aws_s3_bucket.bucket1.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
#resource "aws_s3_bucket_ownership_controls" "own-control-public-content" {
#  bucket = aws_s3_bucket.bucket1.id
#  rule {
#    object_ownership = "BucketOwnerPreferred"
#  }
#}

resource "aws_s3_bucket_policy" "s3_public_content_policy" {
  bucket     = aws_s3_bucket.bucket1.id
  policy     = data.aws_iam_policy_document.web-content-policy.json
}