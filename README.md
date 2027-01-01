# RBS Application Infrastructure

Infrastructure-as-code and CI/CD documentation for deploying the RBS application on AWS.

The project provisions an AWS environment with Terraform, deploys the frontend to Amazon S3 and CloudFront, runs the .NET backend on Amazon EKS, and uses Amazon RDS for the SQL Server database.

## Technology Stack

| Area | Technology |
| --- | --- |
| Frontend | React, TypeScript, Vite |
| Backend | .NET 8, ASP.NET Core |
| Database | Microsoft SQL Server on Amazon RDS |
| Infrastructure | Terraform |
| Container platform | Amazon EKS, Kubernetes, Docker |
| CI/CD | Jenkins |
| Code quality | SonarQube |
| AWS services | S3, CloudFront, EKS, ECR, ALB, RDS, Route 53, ACM, IAM, SNS, VPC, EC2 |

## Architecture

```mermaid
flowchart LR
    User --> CF[CloudFront]
    CF --> S3[S3 Frontend Bucket]

    User --> R53[Route 53]
    R53 --> ALB[Application Load Balancer]
    ALB --> K8S[Kubernetes Ingress]
    K8S --> API[EKS Backend Pods]

    API --> RDS[(RDS for SQL Server)]
    API --> ECR[Amazon ECR]

    subgraph AWS VPC
        ALB
        API
        RDS
        Bastion[Bastion EC2]
    end
```

The frontend is served from a private S3 bucket through CloudFront. The backend API runs in private EKS subnets behind an internet-facing Application Load Balancer. The RDS SQL Server instance is kept in private subnets and is accessed through the bastion host or another approved network path.

## Repository Structure

```text
RBS/
├── deployment/
│   ├── dev/
│   ├── uat/
│   └── prod/
│       ├── *.tf
│       ├── scripts/
│       └── AWSLoadBalancerController.json
└── kubernetes-manifests/
    ├── dev/
    ├── uat/
    └── prod/

RBS-app/
├── RBS-Frontend/
└── RBS-Backend/
```

## AWS Resources

Terraform creates and configures the following resources:

- VPC, public and private subnets, route tables, NAT gateway, and internet gateway
- EKS cluster and managed worker node group
- ECR repository for backend container images
- RDS for SQL Server
- Bastion EC2 instance
- S3 bucket for the React frontend
- CloudFront distribution
- ACM certificates
- Route 53 DNS records or delegated subdomain
- Application Load Balancer through the AWS Load Balancer Controller
- IAM roles and policies
- SNS notification topic and subscription
- Security groups for compute and database access

Environment-specific Terraform configurations are located in `deployment/dev`, `deployment/uat`, and `deployment/prod`.

## Terraform Files

| File | Purpose |
| --- | --- |
| `main.tf` | Configures the AWS provider and Terraform state backend |
| `variables.tf` | Defines environment-specific values and resource defaults |
| `vpc.tf` | Creates the VPC, subnets, routing, and network gateways |
| `iam.tf` | Creates IAM roles and policies |
| `iam-oidc.tf` | Creates the EKS OIDC provider for Kubernetes service integrations |
| `rds.tf` | Creates the RDS SQL Server instance and database subnet group |
| `bastion.tf` | Creates the bastion EC2 instance |
| `securitygroup.tf` | Creates security groups for AWS resources |
| `eks.tf` | Creates the EKS cluster and associated resources |
| `eks-nodegroup-launch-template.tf` | Defines the EKS worker node configuration |
| `ecr.tf` | Creates ECR and can prepare the backend image and database configuration |
| `s3-bucket.tf` | Creates the private frontend bucket and uploads the frontend build |
| `cloudfront.tf` | Creates the CloudFront distribution for the frontend |
| `acm.tf` | Requests an ACM certificate |
| `route53.tf` | Creates the DNS zone or DNS records |
| `sns.tf` | Creates the SNS topic and subscription |

## Prerequisites

### Required tools

- [Terraform](https://developer.hashicorp.com/terraform/tutorials/aws-get-started/install-cli)
- [AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)
- [kubectl](https://kubernetes.io/docs/tasks/tools/)
- [Helm](https://helm.sh/docs/intro/install/)
- [Docker](https://docs.docker.com/engine/install/)
- [.NET 8 SDK](https://dotnet.microsoft.com/download/dotnet/8.0) for backend development
- [Node.js and npm](https://nodejs.org/) for frontend development

### AWS requirements

- An AWS account for the target environment
- AWS credentials with permission to manage the resources in this project
- An existing S3 bucket for Terraform remote state
- A domain or delegated subdomain in Route 53
- A SQL Server password that is available when running Terraform

Before deployment, review all values in `variables.tf`, especially region, availability zones, CIDR blocks, instance sizes, domain names, tags, database settings, and credentials.

> [!WARNING]
> Do not commit AWS credentials, database passwords, private keys, or other secrets to the repository. Use environment variables, protected Jenkins credentials, or a secrets manager.

## Deploy the Development Environment

The following commands assume the repository root is the current directory.

### 1. Configure AWS credentials

```bash
aws configure
aws sts get-caller-identity
```

### 2. Configure Terraform variables

Open `deployment/dev/variables.tf` and update placeholders such as:

- AWS region
- environment and project tags
- EKS cluster settings
- RDS instance settings
- S3 bucket names
- Route 53 domain
- SNS email address
- bastion key names

For a required secret such as `mssql_admin_password`, provide it as a Terraform variable rather than placing it in a tracked file.

### 3. Initialize and review Terraform

```bash
cd deployment/dev
terraform init
terraform fmt -check
terraform validate
terraform plan
```

### 4. Apply the infrastructure

```bash
terraform apply
```

Provisioning may take 20 minutes or more. While it is running, Terraform will create the Route 53 hosted zone for the configured subdomain. If the subdomain is delegated, add the zone's NS records to the parent DNS zone so DNS queries reach the new hosted zone.

After the apply completes, collect:

- RDS endpoint and administrator username
- Bastion public DNS name or IP address
- Bastion private key
- EKS cluster name
- CloudFront domain name

### 5. Create the application database

RDS creates the SQL Server instance but does not create the application database automatically.

1. Use the bastion host or another approved private network path.
2. Connect to RDS with SQL Server Management Studio, Azure Data Studio, DBeaver, or another SQL client.
3. Create the database named by `mssql_db_name`, which defaults to `MoviesDb`.

The deployment scripts render database values into the backend connection configuration.

## Deploy the Backend to EKS

After Terraform creates the cluster, configure local access:

```bash
aws eks update-kubeconfig \
  --region us-west-2 \
  --name rbs-cluster-dev
```

Use the cluster name and region configured in `variables.tf`.

### 1. Create AWS IAM and service-account resources

```bash
cd ../../kubernetes-manifests/dev

kubectl apply -f 1-aws-auth.yml
kubectl apply -f 2-service-account.yml
```

### 2. Install the AWS Load Balancer Controller

Add and update the Helm repository:

```bash
helm repo add eks https://aws.github.io/eks-charts
helm repo update
```

Install the controller:

```bash
helm install aws-load-balancer-controller eks/aws-load-balancer-controller \
  --namespace kube-system \
  --set clusterName=rbs-cluster-dev \
  --set serviceAccount.create=false \
  --set serviceAccount.name=aws-load-balancer-controller
```

### 3. Deploy the application resources

```bash
kubectl apply -f 3-namespace.yml
kubectl apply -f 4-deployment-app.yml
kubectl apply -f 5-service-app.yml
kubectl apply -f 6-ingress.yml
```

Replace `rbs-cluster-dev` with the deployed EKS cluster name if it differs.

### 4. Verify the deployment

```bash
kubectl get nodes
kubectl get all -n RBS
kubectl get ingress -n RBS
kubectl describe ingress -n RBS
```

Wait for the Ingress to receive an address. Then create a Route 53 alias record for `api.dev.example.com` that points to the provisioned Application Load Balancer. Replace the example domain with the value configured in `variables.tf`.

Example application URLs:

- API: `https://api.dev.example.com/swagger/index.html`
- Frontend: `https://fe.dev.example.com`

## Deploy UAT and Production

For UAT and production:

1. Select the corresponding directory under `deployment/`.
2. Update `variables.tf` for region, environment tags, resource sizes, cluster names, and domain names.
3. Initialize and apply the Terraform configuration.
4. Use the matching directory under `kubernetes-manifests/`.
5. Update Kubernetes manifest names and cluster names where they reference the environment.

Production does not create a new parent hosted zone when it already exists. Configure `route53.tf` with the existing hosted zone ID and create only the required DNS records.

The UAT and production steps follow the development flow, but should always be reviewed and approved separately before infrastructure changes or secret updates are applied.

## Jenkins CI/CD

The repository includes separate pipeline definitions for the frontend and backend.

| Pipeline | Repository component | Typical deployment |
| --- | --- | --- |
| Frontend | `RBS-app/RBS-Frontend/jenkinsfile` | Build with npm and publish to S3 |
| Backend | `RBS-app/RBS-Backend/jenkinsfile` | Build and push the Docker image to ECR, update EKS, and run database migrations |

### Jenkins prerequisites

Install or configure:

- Jenkins with Pipeline support
- GitHub and AWS Credentials plugins
- Pipeline: AWS Steps
- S3 Publisher
- Docker
- AWS CLI
- Node.js and npm
- kubectl

The Jenkins server must also have access to the AWS accounts and EKS clusters targeted by each pipeline.

### Required credential types

Create environment-specific protected credentials in Jenkins for:

- GitHub credentials or a personal access token
- AWS access keys
- Bastion SSH private keys
- SonarQube credentials or tokens, if SonarQube analysis is enabled

Use one Jenkins credential ID consistently across the pipeline and repository configuration.

### Configure a pipeline

1. Create a Jenkins Pipeline item.
2. Add the GitHub repository as the pipeline source.
3. Configure a GitHub webhook or SCM polling trigger.
4. Select the repository Jenkinsfile.
5. Add the required credentials to Jenkins.
6. Run the pipeline once manually to validate the configuration.

The frontend pipeline should publish branch-specific builds to the appropriate S3 environment bucket. The backend pipeline should build the image, push it to the environment ECR repository, update the Kubernetes deployment, and run database migrations through the bastion host.

## SonarQube Integration

1. Configure a Jenkins SonarQube server connection.
2. Install and configure a SonarScanner for Jenkins.
3. Create a SonarQube project for the backend.
4. Configure project authentication and Jenkins analysis settings.
5. Run the backend pipeline and review the analysis result.

Official setup documentation:

- [SonarQube Jenkins integration](https://docs.sonarsource.com/sonarqube/latest/analyzing-source-code/ci-integration/jenkins-integration/global-setup/)

## Bastion Database Setup

The bastion host can be used to run .NET Entity Framework migrations and database operations.

Install the required tools on the bastion:

- .NET 8 runtime and SDK
- `dotnet-ef` 8.x

```bash
dotnet tool install --global dotnet-ef --version 8.*
export PATH="$PATH:$HOME/.dotnet/tools"
```

Clone the backend repository on the bastion and update its environment-specific database settings. A deployment script should replace placeholder connection values with the RDS endpoint, database name, and credentials for that environment.

> [!IMPORTANT]
> Use a protected secrets store or Jenkins credentials for database credentials. Avoid storing plaintext passwords in shell scripts or Kubernetes manifests.

## Local Application Development

### Frontend

```bash
cd RBS-app/RBS-Frontend
npm install
npm run dev
```

Other available scripts:

```bash
npm run build
npm run lint
npm run preview
```

### Backend

```bash
cd RBS-app/RBS-Backend
dotnet restore Movies.sln
dotnet build Movies.sln
```

Update `Movies.Presentation/appsettings.json` or use environment-specific configuration for a local SQL Server connection.

## Environment Cleanup

Before destroying an environment:

1. Empty the environment S3 bucket.
2. Delete container images from ECR if required by retention or policy.
3. Delete environment DNS records and, when appropriate, the hosted zone.
4. Remove Kubernetes-created resources, including load balancers, that Terraform did not manage.
5. Destroy infrastructure from the environment directory:

```bash
cd deployment/dev
terraform destroy
```

Use `uat` or `prod` instead of `dev` for the corresponding environment.

If a VPC deletion error occurs, verify that no Kubernetes or manually created resources remain attached to the VPC. After they are removed, run `terraform destroy` again.

## Troubleshooting

### Terraform state errors

- Confirm the S3 state bucket exists.
- Confirm AWS credentials have access to the bucket.
- Review `terraform init` output for backend configuration mismatches.

### EKS access denied

- Run `aws sts get-caller-identity`.
- Refresh kubeconfig with `aws eks update-kubeconfig`.
- Verify the IAM user or role is included in `1-aws-auth.yml`.

### Ingress has no address

- Verify the AWS Load Balancer Controller is running in `kube-system`.
- Confirm the controller service account and IAM role configuration.
- Review the Ingress events and controller logs:

```bash
kubectl get pods -n kube-system
kubectl describe ingress -n RBS
kubectl logs -n kube-system deployment/aws-load-balancer-controller
```

### Database connection failures

- Verify that RDS is in the expected private subnet.
- Confirm the bastion security group can reach SQL Server port 1433.
- Confirm the backend security group and RDS security group allow the required traffic.
- Verify the endpoint, database name, username, and password.

### Frontend or API DNS failures

- Confirm ACM certificate validation is complete.
- Verify Route 53 aliases point to the current CloudFront distribution or ALB.
- Confirm NS delegation for a new subdomain.
