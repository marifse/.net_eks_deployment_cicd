resource "aws_db_instance" "db_mssql" {
  depends_on                = ["aws_db_subnet_group.db_subnet_group"]
  identifier                = "${var.PROJECT_TAG}-rbs-mssql-${var.ENV_TAG}"
  allocated_storage         = var.rds_allocated_storage
  #max_allocated_storage     = var.rds_max_allocated_storage
  license_model            = "license-included"
  storage_type              = "gp2"
  engine                    = "sqlserver-ex"
  engine_version            = var.rds_mssql_version
  instance_class            = var.rds_instance_class
  multi_az                  = var.rds_multi_az
  username                  = var.mssql_admin_username
  password                  = var.mssql_admin_password
  vpc_security_group_ids    = ["${aws_security_group.rds-sg.id}"]
  db_subnet_group_name      = "${aws_db_subnet_group.db_subnet_group.id}"
  backup_retention_period   = var.rds_backup_retention_period
  skip_final_snapshot       = var.skip_final_snapshot
  #publicly_accessible      = var.rds_publically_accessible
  final_snapshot_identifier = "${var.PROJECT_TAG}-mssql-final-snapshot-${var.ENV_TAG}"
}

resource "aws_db_subnet_group" "db_subnet_group" {
  name        = "${var.PROJECT_TAG}-mssql-subnet-group-${var.ENV_TAG}"
  description = "The ${var.ENV_TAG} rds-mssql private subnet group."
  subnet_ids  = aws_subnet.private.*.id

  tags = {
    Name = "${var.PROJECT_TAG}-rds-subgroup-${var.ENV_TAG}"
  }
}
