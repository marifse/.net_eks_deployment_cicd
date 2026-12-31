data "template_file" "init" {
  template = "${file("scripts/db_changes_api.sh")}"
  vars = {
    rds_address = "${aws_db_instance.db_mssql.address}",
    rds_pass = "${var.mssql_admin_password}",
    rds_username = "${var.mssql_admin_username}",
    rds_db_name = "${var.mssql_db_name}"
    fe_url = "https://fe.${var.domain_name}"
  }
  depends_on = [aws_db_instance.db_mssql]
}


resource "aws_ecr_repository" "repo1" {
  name = "${var.PROJECT_TAG}-backend-${var.ENV_TAG}"
  depends_on = [aws_db_instance.db_mssql, aws_s3_bucket.bucket1]
  tags = {
    Name = "${var.PROJECT_TAG}-api-${var.ENV_TAG}"
  }
  provisioner "local-exec" {
   	command = "chmod +x ./scripts/db_changes_api.sh && ${data.template_file.init.rendered}"
  }
   provisioner "local-exec" {
   	command = "export ECR_API_URL=${aws_ecr_repository.repo1.repository_url} && chmod +x ./scripts/ecr_push.sh && ./scripts/ecr_push.sh $ECR_API_URL"
  }
}

