# Production Environment Configuration
terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# Local values for prod environment
locals {
  environment = "prod"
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
      cidr_blocks = [var.vpc_cidr]  # Restrict SSH to VPC only in prod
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

  root_volume_size = 50  # Larger volume for prod
  common_tags      = local.common_tags
}

# S3-CloudFront Module
module "s3_cloudfront" {
  source = "../../modules/s3-cloudfront"

  bucket_name         = "${var.project_name}-${local.environment}-static-content"
  enable_versioning   = true  # Enable versioning for prod
  cloudfront_comment  = "CloudFront distribution for ${local.environment} environment"
  price_class         = "PriceClass_All"  # Global distribution for prod
  common_tags         = local.common_tags
}

# RDS Module
module "rds" {
  source = "../../modules/rds"

  db_identifier       = "${var.project_name}-${local.environment}-db"
  engine              = "mysql"
  engine_version      = "8.0"
  instance_class      = "db.t3.small"  # Larger instance for prod
  allocated_storage   = 100
  max_allocated_storage = 1000
  database_name       = var.database_name
  master_username     = var.db_username
  master_password     = var.db_password
  vpc_id              = module.vpc.vpc_id
  subnet_ids          = module.vpc.private_subnet_ids
  allowed_security_groups = [module.ec2.security_group_id]
  
  backup_retention_period = 30  # 30 days backup for prod
  skip_final_snapshot     = false  # Create final snapshot for prod
  deletion_protection     = true  # Enable deletion protection for prod
  monitoring_interval     = 60  # Enhanced monitoring for prod
  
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
  public_access_cidrs     = var.eks_public_access_cidrs  # Restricted for prod
  
  node_group_key_name = var.key_name
  
  node_groups = {
    prod-workers = {
      capacity_type    = "ON_DEMAND"
      instance_types   = ["t3.medium"]  # Larger for prod
      ami_type         = "AL2_x86_64"
      disk_size        = 50
      desired_size     = 3  # Higher for prod
      max_size         = 6
      min_size         = 2
      max_unavailable  = 1
      tags = {
        NodeGroup = "prod-workers"
      }
    }
    prod-spot-workers = {
      capacity_type    = "SPOT"  # Cost optimization
      instance_types   = ["t3.medium", "t3.large"]
      ami_type         = "AL2_x86_64"
      disk_size        = 50
      desired_size     = 2
      max_size         = 4
      min_size         = 0
      max_unavailable  = 1
      tags = {
        NodeGroup = "prod-spot-workers"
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
    aws-ebs-csi-driver = {
      version                  = null
      resolve_conflicts        = "OVERWRITE"
      service_account_role_arn = null
    }
  }

  enabled_cluster_log_types = ["api", "audit", "authenticator", "controllerManager", "scheduler"]  # Full logging for prod
  
  common_tags = local.common_tags
}
