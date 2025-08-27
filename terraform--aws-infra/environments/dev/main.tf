# Development Environment Configuration
terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# Local values for dev environment
locals {
  environment = "dev"
  common_tags = {
    Environment = local.environment
    Project     = var.project_name
    ManagedBy   = "Terraform"
  }
}

# VPC Module
module "vpc" {
  source = "../../modules/vpc"

  vpc_name             = "${var.project_name}-${local.environment}-vpc"
  vpc_cidr             = var.vpc_cidr
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  availability_zones   = var.availability_zones
  common_tags          = local.common_tags
}

# EC2 Module
module "ec2" {
  source = "../../modules/ec2"

  instance_name  = "${var.project_name}-${local.environment}-web"
  instance_count = var.ec2_instance_count
  instance_type  = var.ec2_instance_type
  key_name       = var.key_name
  vpc_id         = module.vpc.vpc_id
  subnet_ids     = module.vpc.public_subnet_ids

  ingress_rules = [
    {
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    },
    {
      from_port   = 80
      to_port     = 80
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    },
    {
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    }
  ]

  common_tags = local.common_tags
}

# S3-CloudFront Module
module "s3_cloudfront" {
  source = "../../modules/s3-cloudfront"

  bucket_name         = "${var.project_name}-${local.environment}-static-content"
  enable_versioning   = false
  cloudfront_comment  = "CloudFront distribution for ${local.environment} environment"
  common_tags         = local.common_tags
}

# RDS Module
module "rds" {
  source = "../../modules/rds"

  db_identifier       = "${var.project_name}-${local.environment}-db"
  engine              = "mysql"
  engine_version      = "8.0"
  instance_class      = "db.t3.micro"
  allocated_storage   = 20
  database_name       = var.database_name
  master_username     = var.db_username
  master_password     = var.db_password
  vpc_id              = module.vpc.vpc_id
  subnet_ids          = module.vpc.private_subnet_ids
  allowed_security_groups = [module.ec2.security_group_id]
  
  backup_retention_period = 1  # Minimal for dev
  skip_final_snapshot     = true  # Skip for dev
  deletion_protection     = false  # Disable for dev
  
  common_tags = local.common_tags
}

# EKS Module
module "eks" {
  source = "../../modules/eks"

  cluster_name         = "${var.project_name}-${local.environment}-eks"
  kubernetes_version   = var.kubernetes_version
  vpc_id               = module.vpc.vpc_id
  subnet_ids           = concat(module.vpc.public_subnet_ids, module.vpc.private_subnet_ids)
  private_subnet_ids   = module.vpc.private_subnet_ids
  
  endpoint_private_access = true
  endpoint_public_access  = true
  public_access_cidrs     = ["0.0.0.0/0"]  # Open for dev
  
  node_group_key_name = var.key_name
  
  node_groups = {
    dev-workers = {
      capacity_type    = "ON_DEMAND"
      instance_types   = ["t3.small"]  # Smaller for dev
      ami_type         = "AL2_x86_64"
      disk_size        = 20
      desired_size     = 1  # Minimal for dev
      max_size         = 2
      min_size         = 1
      max_unavailable  = 1
      tags = {
        NodeGroup = "dev-workers"
      }
    }
  }

  cluster_addons = {
    coredns = {
      version                  = null
      resolve_conflicts        = "OVERWRITE"
      service_account_role_arn = null
    }
    kube-proxy = {
      version                  = null
      resolve_conflicts        = "OVERWRITE"
      service_account_role_arn = null
    }
    vpc-cni = {
      version                  = null
      resolve_conflicts        = "OVERWRITE"
      service_account_role_arn = null
    }
  }

  enabled_cluster_log_types = ["api", "audit"]  # Minimal logging for dev
  
  common_tags = local.common_tags
}
