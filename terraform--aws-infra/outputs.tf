# Root Outputs Configuration
output "project_info" {
  description = "Project information"
  value = {
    project_name = var.project_name
    environment  = var.environment
    aws_region   = var.aws_region
  }
}

# Note: These outputs would be available when using modules directly from root
# For environment-specific deployments, outputs should be defined in environment files

# Example outputs that could be used if modules are called from root:
# output "vpc_id" {
#   description = "ID of the VPC"
#   value       = module.vpc.vpc_id
# }

# output "ec2_instance_ids" {
#   description = "IDs of EC2 instances"
#   value       = module.ec2.instance_ids
# }

# output "cloudfront_domain_name" {
#   description = "CloudFront distribution domain name"
#   value       = module.s3_cloudfront.cloudfront_domain_name
# }

# output "rds_endpoint" {
#   description = "RDS instance endpoint"
#   value       = module.rds.db_instance_endpoint
#   sensitive   = true
# }
