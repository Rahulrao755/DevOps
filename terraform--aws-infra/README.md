# Terraform AWS Infrastructure

This repository contains Terraform modules and configurations for deploying AWS infrastructure across multiple environments.

## Structure

```
terraform--aws-infra/
├── modules/                    # Reusable Terraform modules
│   ├── vpc/                   # VPC module with subnets, IGW, route tables
│   ├── ec2/                   # EC2 instances with security groups
│   ├── s3-cloudfront/         # S3 bucket with CloudFront distribution
│   └── rds/                   # RDS database with subnet groups
├── environments/              # Environment-specific configurations
│   ├── dev/                   # Development environment
│   └── prod/                  # Production environment
├── provider.tf               # AWS provider configuration
├── variables.tf              # Root-level variables
├── outputs.tf                # Root-level outputs
└── README.md                 # This file
```

## Modules

### VPC Module
- Creates VPC with public and private subnets
- Sets up Internet Gateway and route tables
- Configurable CIDR blocks and availability zones

### EC2 Module
- Deploys EC2 instances with security groups
- Supports multiple instances across subnets
- Configurable instance types and ingress rules

### S3-CloudFront Module
- Creates S3 bucket with proper security settings
- Sets up CloudFront distribution with OAI
- Configurable caching and distribution settings

### RDS Module
- Deploys RDS instance with subnet groups
- Configurable engine, version, and instance class
- Security groups and backup configurations

## Usage

### Environment Deployment

1. **Navigate to environment directory:**
   ```bash
   cd environments/dev  # or environments/prod
   ```

2. **Create terraform.tfvars file:**
   ```hcl
   project_name = "my-project"
   key_name     = "my-key-pair"
   db_password  = "secure-password"
   
   # Override defaults as needed
   vpc_cidr = "10.0.0.0/16"
   availability_zones = ["us-west-2a", "us-west-2b"]
   ```

3. **Initialize and deploy:**
   ```bash
   terraform init
   terraform plan
   terraform apply
   ```

### Module Usage

You can also use individual modules in your own configurations:

```hcl
module "vpc" {
  source = "./modules/vpc"
  
  vpc_name           = "my-vpc"
  vpc_cidr          = "10.0.0.0/16"
  availability_zones = ["us-west-2a", "us-west-2b"]
  common_tags       = {
    Environment = "dev"
    Project     = "my-project"
  }
}
```

## Prerequisites

- Terraform >= 1.0
- AWS CLI configured with appropriate credentials
- AWS key pair created for EC2 instances

## Configuration

### Required Variables

- `key_name`: AWS key pair name for EC2 instances
- `db_password`: Master password for RDS instance

### Optional Variables

- `project_name`: Name of the project (default: "my-project")
- `aws_region`: AWS region (default: "us-west-2")
- `vpc_cidr`: VPC CIDR block (default: "10.0.0.0/16")
- `ec2_instance_type`: EC2 instance type (default: "t3.micro")

## Environment Differences

### Development
- Smaller instance sizes
- Minimal backup retention
- Deletion protection disabled
- SSH access from anywhere

### Production
- Larger instance sizes
- Extended backup retention
- Deletion protection enabled
- SSH access restricted to VPC
- Enhanced monitoring enabled

## Security Considerations

- RDS instances are deployed in private subnets
- Security groups follow least privilege principle
- Storage encryption enabled by default
- S3 buckets have public access blocked

## State Management

For production use, configure remote state storage:

1. Create S3 bucket for state storage
2. Create DynamoDB table for state locking
3. Uncomment and configure backend in `provider.tf`

## Contributing

1. Follow Terraform best practices
2. Update documentation for any changes
3. Test changes in development environment first
4. Use consistent naming conventions

## License

This project is licensed under the MIT License.
