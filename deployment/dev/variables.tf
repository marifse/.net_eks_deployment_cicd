# aws provider variables
variable "AWS_ACCESS_KEY" {
    default = ""
}
variable "AWS_SECRET_KEY" {
    default = ""
}
variable "AZ_COUNT" {
    default = "2"
}
variable "AWS_REGION" {
    default = "us-west-2"
}
variable "PROJECT_TAG" {
    default = "rbs"
}
variable "ENV_TAG" {
    default = "dev"
}

# VPC Variables
variable "VPC_CIDR_BLOCK" {
    default =  "10.0.0.0/16"
}
variable "SUBNET_CIDR_BITS" {
    default = 8
}  

# RDS
variable "RDS_CIDR_IN" {
  default = "0.0.0.0/0"
}
variable "rds_allocated_storage" {
  default = 100
}
variable "rds_max_allocated_storage" {
  default = 500
}
variable "rds_instance_class" {
  default = "db.t3.medium"
}
variable "rds_multi_az" {
  default = false
}
variable "mssql_admin_username" {
  default = "admin"
}
variable "rds_mssql_version" {
  default = "15.00.4073.23.v1"
}

variable "mssql_admin_password" {
  description = "Password for database"
}
variable "mssql_db_name"{
  default = "MoviesDb"
}
variable "skip_final_snapshot" {
  default = true
}
variable "rds_backup_retention_period" {
  default = "7"
}
variable "rds_publically_accessible" {
  default = "true"
}

#bastion
variable "BASTION_AMI_ID" {
  default = "ami-04e5276ebb8451442"
}
variable "BASTION_INSTANCE_TYPE" {
  default = "t2.micro"
}
variable "PUBLIC_KEY" {
  default = "webapp-key.pub"
}
variable "PRIVATE_KEY" {
  default  = "webapp-key"
}

#EKS Variables
variable "CLUSTER_VER" {
    default = "1.29"
}
variable DES_SIZE_NODEGROUP {
    default  = 1
}
variable MAX_SIZE_NODEGROUP {
    default  = 5
}
variable MIN_SIZE_NODEGROUP {
    default = 1
}
variable AMI_TYPE_NODEGROUP {
    default = "AL2_x86_64"
}
variable "CAPCITY_TYPE_NODEGROUP" {
    default = "ON_DEMAND"
}
variable "DISK_SIZE_NODEGROUP" {
    default = 20
}
variable "INSTANCE_TYPE_NODEGROUP" {
    default = "t2.medium"
}             

#S3 Variables
variable "web_bucket_name" {
    default = "rbs"
}
variable "DEFAULT_USER" {
  default = "ubuntu"
}

#Route53 Variables
variable "domain_name" {
    default = "dev.example.com"
}

#SNS
variable "SNS_EMAIL" {
  default = "abc@gmail.com"
}
#variable "fe_url" {
#  default = "https://fe.dev.example.com"
#}

#variable "APP_BASE_URL"{
#  default = "https://api.dev.example.com/"
#}
#variable "filename" {
#  default = "my-ecr-output"
#}