# RBS

**<u>App Stack Deployment on AWS Cloud using Terraform</u>**

This step-by-step guide is about to detail the steps involved in provisioning the architecture on AWS cloud for hosting a .NET app stack with react as frontend and deploying the stack over that architecture.

**About Application Stack:**

The application stack is composed of Frontend microservice developed in react while the backend is in .net 8.0 with database running on MS SQL Server. This sample code repository is taken from are located at below links.

Main Code Repo
<https://github.com/marifse/YoutubeVideos.git>

Backend Code
<https://github.com/marifse/YoutubeVideos/tree/main/Movies%20Docker%20MSSQL/Movies.Presentation>

FrontEnd Code
<https://github.com/marifse/YoutubeVideos/tree/main/Movies%20Docker%20MSSQL/Movies.Presentation/Client/movies>

**About AWS Architecture:**

The application stack is deployed on AWS Cloud using the below services:

1.  S3 \>\> Simple Storage Service for hosting react frontend

2.  CloudFront \>\> As CDN integrated with S3 for cache performance and security

3.  EKS \>\> Elastic Kubernetes Service for hosting .NET backend service

4.  ECR \>\> Elastic Container Registry for storing .NET backend docker images

5.  ALB \>\> Application Load Balancer in front of EKS Service

6.  RDS \>\> Relational Database Service for managed MS SQL Server Database Service

7.  Route53 \>\> For hosting DNS zones

8.  ACM \>\> AWS Certificate Manager for using SSL Certs to be used with CloudFront CDN and AWS ALB HTTPS Listener

9.  IAM \>\> Identity Access & Management for Policies and Roles to be used for the AWS Services

10. SNS \>\> Simple Notification Service for getting notifications

11. VPC \>\> Virtual Private Cloud for setting up Virtual network for your architecture

12. EC2 \>\> Elastic Compute Cloud for running bastion / jump server and EKS worker nodes

The application stack is deployed in a way that the Backend Service is deployed on AWS EKS in private subnets similarly the database for the backend also deployed on RDS in private subnet group, the backend service is exposed to internet using ALB ingress load balancer which is in public subnet, this enhances security and make these not accessible directly over the internet. The backend service is deployed on EKS in auto-scaling mode for which you will be defining the number of worker nodes in variables.tf file and the number of pods for deployment in Kubernetes manifests.

Similarly, the Frontend service is deployed on S3 bucket which is also not directly exposed to internet but being accessible using the CDN CloudFront service. The frontend is on S3 which is already highly available and serverless so there is no auto-scaling configuration that can be defined for that.

**About Terraform:**

The terraform script is used to automate the architecture provisioning and application deployment over that architecture. We have written our terraform script in the terraform files, separating each service into its own file for better management and easy code reading though you can put all of code/script into a single file.

1.  **Main.tf**

> This file is to define the AWS provider and the backend configuration for terraform state files.

2.  **Variables.tf**

To define all the variables being used in terraform scripts for resource specifications, you need to change the values to whatever applicable as per your need in this variables.tf file for multi environments.

3.  **Vpc.tf**

This file is provisioning the VPC along with public (for bastion, ALB) and private subnets (for EKS and database) in multiple availability zones, along with all other associated components like Elastic IPs, Route Tables, Internet Gateway, NAT Gateway etc.

4.  **Iam.tf**

This file is to define all the policies and roles being used for resources provisioning and access sharing between the resources.

5.  **Rds.tf**

This is provisioning the private db subnet group, and MSSQL database in that private subnet group on AWS RDS Services.

**Note**: Remember that the database, to be used for the backend Api, on MSSQL RDS cannot be created while creating the instance that only can be created using the MSSQL studio or any other client with bastion as SSH tunnel, once this instance has been ready.

6.  **S3-bucket.tf**

This is provisioning one S3 bucket with public access blocked and website hosting on that bucket enabled and a policy for this bucket, along with running local provisioner which is executing a shell script to upload the frontend react content into the s3 bucket.

7.  **Cloudfront.tf**

This is to create the CloudFront CDN distribution with origin as the S3 bucket which we are creating for hosting our react app. This CloudFront distribution has the alias for the frontend as fe.dev.example.com and https redirect with https listener and SSL certificate association.

8.  **EKS**

This is provisioning the AWS EKS Cluster along with the EKS worker nodes in private subnets and it also adding the required add-ons to the cluster.

9.  **EKS-Node-Group-Launch-Template.tf**

This is used to define the specs like instance type, security groups, volume size, type and encryption for the Worker Nodes in AWS EKS Cluster.

10. **ECR.tf**

It is used to store the docker images for the .NET backend Api, once the image is built it will be pushed to this repository which is private.

It contains two local provisioner exec which will post the provisioned database on RDS parameters to the bash script by rendering the data into the script which will modify the connection string in the appsettings.json file in backend Api directory and then the other scrip ecr_push will build the image and push that image to this ECR repository.

11. **ACM.tf**

This is being used to create the Wildcard SSL certificate for dev.example.com as this certificate is going to be used in CloudFront distribution and the ingress ALB for https listeners.

12. **Route53.tf**

This is going to be used to create the DNS zone for our subdomain dev.example.com and then creating the DNS records for frontend against the cloudfront distribution and SSL certificate validation.

**Note1**: Remember that as soon this DNS zone will be created after running the “terraform apply” command, the NS records will be auto created, and those NS records will be required to put into the main root DNS zone for domain example.com in management account.

**Note2:** For prod account we will not be creating the DNS zone, as the DNS zone is already there for main root domain, and we will only be creating the DNS records using the route53.tf file in already created zone.

13. **Bastion.tf**

This file is creating an EC2 instance in public subnet which will be used to get access to the resources provisioned in private subnet into the same VPC. This EC2 instance is provisioned with user-data script which can be used to install the required software, or any config required by you.

14. **Security-group.tf**

This file is provisioning the security groups which being used for multiple resources like EC2, RDS, EKS, EKS worker nodes, ALB etc.

15. **Sns.tf**

This is creating the SNS subscription and topic which can later be used to get notifications on the subscribed topic (here is the email address) for any event that can be set in CloudWatch.

16. **Iam-oidc.tf**

This is creating the OpenID connect provider for EKS which will be used for provisioning the AWS Load Balancer Controller using helm chart which is require for creating the Ingress ALB using the Kubernetes manifests later in section “deploying the backend on EKS”.

The other files besides .tf are the bash scripts and the keys to be used in bastion, which are as below:

1.  **Webapp-key.pub**

2.  **Webapp-key**

These keys being used in bastion instance as a key pair.

3.  **AWSLoadBalancerController.json**

This is to define the policies for AWS Load Balancer Controller.

4.  **./Scripts/db_changes_api.sh**

This bash script is modifying the connection string in backend api configuration file appsettings.json

5.  **. /Scripts/ecr_push.sh**

This bash script is to build the docker image and push that docker image to AWS ECR registry.

6.  **. /Scripts/provision-bastion.sh**

This bash script is to configure the bastion instance with required software installations and configs at the time of provisioning the instance.

The code for terraform for all three environments is available on below GitHub directory, and contains three directories for dev, uat and prod.

<https://github.com/marifse/.net_eks_deployment_cicd/tree/main/deployment>

**About Kubernetes Manifests**

The Kubernetes manifests are written to deploy the backend Api on AWS EKS cluster. As we already know that the frontend will already being deployed using the terraform script, though the backend is not being deployed using the terraform script but only the EKS cluster and its required components for backend are being deployed using the terraform scripts.

The Kubernetes manifests files include the following:

1.  **Aws-auth.yml**

This manifest is only to add IAM user to authentication to EKS cluster so that this user can manage the cluster too, it is mandatory only for adding other users who does not have provisioned this cluster.

2.  **Service-account.yml**

This manifest is to create the service account in kube-system so that the AWS Load Balancer Controller can be created using the helm chart.

3.  **Namespace.yml**

This manifest is creating the namespace for the backend service to be deployed in.

4.  **Deployment-app.yml**

This manifest is for deploying the pods for backend api using the ECR container image in the created RBS namespace previously.

5.  **Service-app.yml**

This manifest is to create the service for the backend api with cluster IP as type.

6.  **Ingress.yml**

This manifest is to create ingress AWS ALB for the backend API against which the A record will be created manually in Route53 DNS zone against “api.dev.example.com”.

**Step by Step Deployment**

This step-by-step deployment will cover deploying the architecture using terraform scripts first and then running the Kubernetes manifests after those. For this below are the pre-requisites:

**Software Pre-Requisites:**

1.  **Terraform:** should be installed on local system, please follow below guide to install the terraform.

<https://developer.hashicorp.com/terraform/tutorials/aws-get-started/install-cli>

2.  **AWS CLI:** should be installed on local system, can follow the below guide to install the aws-cli.

<https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html>

3.  **Kubectl:** should be installed on local system, can follow below guide to install this.

<https://kubernetes.io/docs/tasks/tools/>

4.  **Helm:** should be installed on local system to setup the AWS Load Balancer Controller, can follow below guide to do this.

<https://helm.sh/docs/intro/install/>

5.  **Docker:** should be installed on local system, can follow below guide to install it.

<https://docs.docker.com/engine/install/>

**Other Pre-Requisites:**

1.  AWS Account as Dev or whatever

2.  AWS Access Keys with Admin rights or proper rights

3.  S3 bucket should already be created as here “rbs-proj-terraform-state-dev” to be used for storing Terraform Remote State

4.  Route53 DNS zone for root domain in prod account

**Running the Terraform for Dev**

**Note:** Remember that this code is tested and run on Mac OS.

**Step#1** Open the terraform dev in any visual studio code or cmd by using below command

\# *cd ./dev*

**Step#2** Check the variables.tf file if you want to change any value as per your requirement like domain name, resource specs or resource tags.

**Step#3** Configure AWS profile with below command

\# *aws configure*

**Step#4** Initialize the terraform by below command

\# *terraform init*

**Step#5** Run the terraform plan to check all is okay and ready to be created as required

\# *terraform plan*

**Step#6** Run the terraform apply and prompt yes.

\# *terraform apply*

**Step#7:** As soon it will start to create resources, it will take more than 20 minutes to provision all the resources, meanwhile just after 1-2 minutes the Rout53 DNS zone will be created instantly just after the terraform apply, what you have to do is to go to Route53 DNS zone in AWS console and see there your newly created DNS zone for your sub-domain, you have to note the NS records from there and put them into your main root DNS Zone for that subdomain, so that the queries for that subdomain will be responded by that newly created DNS zone.

<img src="Terraform-and-Kubernetes-assets/media/image1.png" style="width:6.5in;height:4.0625in" />

**Step#8:** Once all the resources have been provisioned, you must note down the RDS DB Instance Host URL and the username, password for that along with the Bastion EC2 instance username and the private key which you have passed for the bastion.

**Step#9:** Using the above details, you have to connect to the RDS DB instance using any client like, DBEaver or Tableplus, on that you must create the connection using ssh tunnel.

<img src="Terraform-and-Kubernetes-assets/media/image2.png" style="width:6.5in;height:4.0625in" />

**Step#10:** Once the connection has been made successful, and you are into the DB instance, you have to create the database with the same name as you have passed in variables.tf file for your database name, as that db name has been passed for making DB connection string using the db_changes_api.sh bash script.

<img src="Terraform-and-Kubernetes-assets/media/image3.png" style="width:6.5in;height:4.0625in" />

That’s all about running the terraform for dev.

**Running the Kubernetes Manifests for Dev:**

**Step#1:** Go into the kubernetes manifest directory using below command

\# *cd ./Kubernetes-manifests/dev*

**Step#2:** Run the below commands to add the authicationn for IAM user and creating the service account.

\# *kubectl apply –f 1-aws-auth.yml*

\# *kubectl apply –f 2-service-account.yml*

**Step#3:** Once the service account has been created, run below helm command to install the AWS Load Balancer Controller.

\# *helm install aws-load-balancer-controller eks/aws-load-balancer-controller -n kube-system --set clusterName=rbs-cluster-dev --set serviceAccount.create=false --set serviceAccount.name=aws-load-balancer-controller*

**Step#4:** Once the AWS Load Balancer Controller has been created, you can run the below commands respectively to create the namespace, deployment, service and ingress controller.

\# *kubectl apply –f 3-namespace.yml*

*\# kubectl apply –f 4-deployment-app.yml*

*\# kubectl apply –f 5-service-app.yml*

*\# kubectl apply –f 6-ingress.yml*

**Step#5:** As soon as your your manifests are applied successfully, you can get the stats by running below command:

*\# kubectl get all –n RBS*

*\# kubectl get ingress –n RBS*

**Step#6:** Once your ingress is ready, you can go to AWS EC2 service and then Application Load Balancer, and there you will find a new ALB created by ingress manifest, you will use that ALB DNS url to create a A record in Route53 DNS zone for your subdomain against the API URL “api.dev.example.com”.

<img src="Terraform-and-Kubernetes-assets/media/image4.png" style="width:6.5in;height:4.0625in" />

Once that all is done, you will have your application ready on below URLS:

<https://api.dev.example.com/swagger/index.html>

[https://fe.dev.example.com](https://fe.dev.example.com/)

**Running the Terraform for UAT**

This will be the same steps as for dev, only you have to adjust the env variables in variables.tf file for proper tagging the environment and resource specifications and domain names.

**Running the Kubernetes Manifests for UAT**

This will be the same steps as for dev, just changing the names from dev to uat when running the commands or manifests wherever applicable.

**Running the Terraform for Prod**

This will be the same step as for dev, only you have to adjust the env variables in variables.tf file for proper tagging the environment and resource specifications and domain names.

And the other difference will be that we will not be creating the DNS zone as the DNS zone we had already created manually because of Dev and UAT NS recording keeping. So we will be using that DNS Zone ID and putting it in route53.tf file and creating the records only using that terraform file.

**Running the Kubernetes Manifests for Prod**

This will be the same steps as for dev, just changing the names from dev to uat when running the commands or manifests wherever applicable.

**Destruction of the environment**

1\. Empty S3 Bucket, ECR and delete added A-record in Route 53. Also remove the load balancer

2\. Go to the folder with the terraform configuration for the current environment

3\. Run the follow command

\# *terraform destroy*

*If a VPC error occurs, you also need to manually delete the VPC "rbs-vpc" and run terraform destroy again just to make sure everything is removed.*


**<u>Step by Step Guide for Jenkins Pipeline</u>**

This step-by-step guide is to present the Jenkins CICD pipelines created for release management of RBS frontend and backend to the deployed architecture in previous guide.

There are two pipelines, one for frontend and one for backend.

1.  Rbs-fe-frontend

2.  Rbs-backend

To set up the RBS front-end and backend pipelines you should have the below pre-requisites ready.

**Pre-Requisites:**

1.  Jenkins Server

2.  Frontend Repository on GitHub

3.  Backend Repository on GitHub

4.  Jenkins Plugins:

    1.  AWS Credentials

    2.  S3-Publisher

    3.  Pipeline: AWS Steps

    4.  Github Integration Plugin

5.  Software installed on Jenkins

    1.  AWS CLI

    2.  Nodejs

    3.  NPM

    4.  Docker (add docker to jenkins)

    5.  Kubectl (sudo mv \$HOME/bin/kubectl /usr/local/bin/)

**<u>Frontend Pipeline</u>**

**Setting up Frontend Pipeline:**

**Note**: Remember you should have all the credentials below added to Jenkins Global Credentials.

1\. GitHub Account credentials with classic token

2\. AWS Dev Account Credentials with Access Keys type AWS Creds

3\. AWS UAT Account Credentials with Access Keys type AWS Creds

4\. AWS Prod Account Credentials with Access Keys type AWS Creds

5\. AWS Dev Account Credentials with Access Keys type Username with Password

6\. AWS UAT Account Credentials with Access Keys type Username with Password

7\. AWS Prod Account Credentials with Access Keys type Username with Password

**Step#1:** Go to frontend GitHub repository and add the webhook with setting to json.

**Step#2:** On jenkins, create new Item, enter the pipeline name, and type as Pipeline and click ok.

**Step#3:** Enter the description as you want

**Step#4**: Enter the project as GitHub project

<img src="Step-by-Step-Guide-for-Jenkins-Pipeline-new-assets/media/image1.png" style="width:6.5in;height:4.0625in" />

**Step#5:** Select the trigger as "GitHub hook trigger for GITScm polling" as shown in below pic.

<img src="Step-by-Step-Guide-for-Jenkins-Pipeline-new-assets/media/image2.png" style="width:6.5in;height:4.0625in" />

**Step#6:** In pipeline definition, select as below, and click save.

<img src="Step-by-Step-Guide-for-Jenkins-Pipeline-new-assets/media/image3.png" style="width:6.5in;height:4.0625in" />

<img src="Step-by-Step-Guide-for-Jenkins-Pipeline-new-assets/media/image4.png" style="width:6.5in;height:4.0625in" />

**Step#7:** Add the below pipeline script named as jenkins file and push it to your frontend source code repository.

pipeline {

agent any

triggers {

githubPush()

}

environment {

AWS_REGION = 'us-east-1'

CRED_DEV = 'rbs-aws-cred-dev'

CRED_UAT = 'rbs-aws-cred-uat'

CRED_PROD = 'rbs-aws-cred-prod'

S3_BUCKET_DEV = 'rbs-frontend-dev'

S3_BUCKET_STAGING = 'rbs-frontend-uat'

S3_BUCKET_PROD = 'rbs-frontend-prod'

FILE_PATH = './config.ts' // Update this to the file you want to modify and upload

OLD_URL = 'https://localhost:3001'

BACKEND_URL_DEV = 'https://api.dev.example.com' // The new URL you want to set for dev backend

BACKEND_URL_UAT = 'https://api.uat.example.com' // The new URL you want to set for staging backend

BACKEND_URL_PROD = 'https://api.example.com' // The new URL you want to set for production backend

}

stages {

stage('Build Dev') {

when {

expression {env.GIT_BRANCH == 'origin/main'}

}

environment {

FILE_PATH = "\${FILE_PATH}"

OLD_URL = "\${OLD_URL}"

BACKEND_URL = "\${BACKEND_URL_DEV}"

}

steps {

git branch: 'main', url: 'https://github.com/marifse/RBS-Frontend.git', credentialsId: '4b7d6dbc-b0a4-47a4-92bd-0b3cf1ff9de4'

script {

// Use sed to replace the old URL with the new URL in the file

sh 'npm install'

sh "sed -i 's\|\${env.OLD_URL}\|\${env.BACKEND_URL}\|g' \${env.FILE_PATH}"

sh "cat \${env.FILE_PATH}"

sh 'npm run build'

sh "ls dist/"

}

}

}

stage('Build UAT') {

when {

expression {env.GIT_BRANCH == 'origin/uat'}

}

environment {

FILE_PATH = "\${FILE_PATH}"

OLD_URL = "\${OLD_URL}"

BACKEND_URL = "\${BACKEND_URL_UAT}"

}

steps {

git branch: 'uat', url: 'https://github.com/marifse/RBS-Frontend.git', credentialsId: '4b7d6dbc-b0a4-47a4-92bd-0b3cf1ff9de4'

script {

// Use sed to replace the old URL with the new URL in the file

sh 'npm install'

sh "sed -i 's\|\${env.OLD_URL}\|\${env.BACKEND_URL}\|g' \${env.FILE_PATH}"

sh "cat \${env.FILE_PATH}"

sh 'npm run build'

sh "ls dist/"

}

}

}

stage('Build Production') {

when {

expression {env.GIT_BRANCH == 'origin/prod'}

}

environment {

FILE_PATH = "\${FILE_PATH}"

OLD_URL = "\${OLD_URL}"

BACKEND_URL = "\${BACKEND_URL_PROD}"

}

steps {

git branch: 'prod', url: 'https://github.com/marifse/RBS-Frontend.git', credentialsId: '4b7d6dbc-b0a4-47a4-92bd-0b3cf1ff9de4'

script {

// Use sed to replace the old URL with the new URL in the file

sh 'npm install'

sh "sed -i 's\|\${env.OLD_URL}\|\${env.BACKEND_URL}\|g' \${env.FILE_PATH}"

sh "cat \${env.FILE_PATH}"

sh 'npm run build'

sh "ls dist/"

}

}

}

stage('Deploy to Development') {

when {

expression {env.GIT_BRANCH == 'origin/main'}

}

environment {

AWS_REGION = "\${AWS_REGION}"

S3_BUCKET = "\${S3_BUCKET_DEV}"

AWS_CREDENTIALS_ID = "\${CRED_DEV}"

}

steps {

deployToS3()

}

}

stage('Deploy to UAT') {

when {

expression {env.GIT_BRANCH == 'origin/uat'}

}

environment {

AWS_REGION = "\${AWS_REGION}"

S3_BUCKET = "\${S3_BUCKET_UAT}"

AWS_CREDENTIALS_ID = "\${CRED_UAT}"

}

steps {

deployToS3()

}

}

stage('Deploy to Production') {

when {

expression {env.GIT_BRANCH == 'origin/prod'}

}

environment {

AWS_REGION = "\${AWS_REGION}"

S3_BUCKET = "\${S3_BUCKET_PROD}"

AWS_CREDENTIALS_ID = "\${CRED_PROD}"

}

steps {

deployToS3()

}

}

}

post {

always {

echo 'Pipeline finished.'

}

success {

echo 'Pipeline succeeded.'

}

failure {

echo 'Pipeline failed.'

}

}

}

def deployToS3() {

withAWS(region: env.AWS_REGION, credentials: env.AWS_CREDENTIALS_ID) {

sh """

aws s3 sync dist s3://\${S3_BUCKET}/ --delete --exclude '.git/\*' --exclude 'Jenkinsfile'

"""

}

}

**Step#8:** Trigger the pipeline one time manually so that it can be triggered automatically the next time.

**Functionality of this pipeline**

What this pipeline is doing is building the build using the npm and pushing it to S3 bucket.

There are conditions for each branch which executed upon which branch triggered. We have added two branched dev and uat, you can add the prod branch too. The UAT branch will fail as there is no bucket to place the build as we do not have spinnned up the uat environment.

**<u>Backend Pipeline</u>**

**Setting up the Backend Pipeline**

1.  **Pre-Requistes for Backend Pipeline:**

In backend pipeline, you will be using the bastion instance of each environment (dev, uat, and prod) as running the db migrations using that bastion instance. For this you should have following installed and configured on each bastion instance in each environment (done on dev environment).

- **.NET 8.0 Runtime**

You can install it using the below article.

https://medium.com/@ulili5/quick-tips-installing-net-8-on-amazon-linux-2023-al2023-16e71d92d165

- **.NET 8.0 Tools**

You can install the .net tools using the below command once you have installed .net 8.0 runtime SDK.

*\# dotnet tool install --global dotnet-ef --version 8.\**

*\# export PATH="\$PATH:\$HOME/.dotnet/tools/"*

- **Clone the backend repo using below URL**

*\# Git clone <https://github.com/marifse/RBS-Backend.git>*

- **Create the bash script with below content**

**Note: Do not forget to replace the db parameters respective to the environment in each script.**

\#!/bin/bash

DB_STRING_FILE_PATH='/home/ec2-user/RBS-Backend/Movies.Presentation/appsettings.json'

export PROG_CS_FILE_PATH='/home/ec2-user/RBS-Backend/Movies.Presentation/Program.cs'

OLD_DB_ADD='database.server'

export OLD_DB_PASS='SuperPassword123'

export OLD_DB_USER='SA'

export OLD_DB_NAME='MoviesDb'

DB_ADD_DEV='rbs-rbs-mssql-dev.chmui66ik6jm.us-east-1.rds.amazonaws.com'

export DB_PASS_DEV='abcd1234dajdjkdks'

export DB_USER_DEV='admin'

export DB_NAME_DEV='MoviesDb'

sed -i "s\|\${OLD_DB_ADD}\|\${DB_ADD_DEV}\|g" "\${DB_STRING_FILE_PATH}"

sed -i "s\|\${OLD_DB_PASS}\|\${DB_PASS_DEV}\|g" "\${DB_STRING_FILE_PATH}"

sed -i "s\|\${OLD_DB_USER}\|\${DB_USER_DEV}\|g" "\${DB_STRING_FILE_PATH}"

sed -i "s\|\${OLD_DB_NAME}\|\${DB_NAME_DEV}\|g" "\${DB_STRING_FILE_PATH}"

sed -i "s\|\${OLD_FE_URL}\|\${FE_URL_DEV}\|g" "\${PROG_CS_FILE_PATH}"

cat \${DB_STRING_FILE_PATH}

**Note:**

Once you have setup all on bastion instance, you should create the ssh key on Jenkins server in global credentials as i have done it for dev ssh key.

**Integrating the SonarQube with Jenkins**

Step#01 Follow section “**Installing the SonarQube Extension for Jenkins**” and “**Installing SonarScanner Instances**” on this below URL.

[**https://docs.sonarsource.com/sonarqube/latest/analyzing-source-code/ci-integration/jenkins-integration/global-setup/**](https://docs.sonarsource.com/sonarqube/latest/analyzing-source-code/ci-integration/jenkins-integration/global-setup/)

Once you done with above, follow below steps on SonarQube Server URL.

Step# 02 Create project on SonarQube URL

<img src="Step-by-Step-Guide-for-Jenkins-Pipeline-new-assets/media/image5.png" style="width:6.5in;height:4.0625in" />

<img src="Step-by-Step-Guide-for-Jenkins-Pipeline-new-assets/media/image6.png" style="width:6.5in;height:4.0625in" />

Step# 03 Once the project created, go to project and then setting and setup analysis setting with jenkins, and follow the instructions given there.

<img src="Step-by-Step-Guide-for-Jenkins-Pipeline-new-assets/media/image7.png" style="width:6.5in;height:4.0625in" />

<img src="Step-by-Step-Guide-for-Jenkins-Pipeline-new-assets/media/image8.png" style="width:6.5in;height:4.0625in" />

<img src="Step-by-Step-Guide-for-Jenkins-Pipeline-new-assets/media/image9.png" style="width:6.5in;height:4.0625in" />

Setting up the backend pipeline is the same as for the frontend except changing the repository URL to backend respository. And the jenkins file for the backend would be as below:

[*The pipeline is available in backend-app repo as jenkinsfile*](https://github.com/marifse/RBS-Backend)

Also there will be two more files of kubernetes manifests, for updating the deployment and services on EKS which are as below:

Deployment-app.yml

Service-app.yml

We have two branches created here, dev and uat. Prod branch you can create later. And also the uat branch trigger will fail as we do not have the ECR ready for uat and also no EKS cluster runninng either.

Thats all. Thanks
