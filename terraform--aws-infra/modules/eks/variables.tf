variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
}

variable "kubernetes_version" {
  description = "Kubernetes version for the EKS cluster"
  type        = string
  default     = "1.27"
}

variable "vpc_id" {
  description = "VPC ID where EKS cluster will be created"
  type        = string
}

variable "subnet_ids" {
  description = "List of subnet IDs for EKS cluster"
  type        = list(string)
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs for EKS node groups"
  type        = list(string)
}

variable "endpoint_private_access" {
  description = "Enable private API server endpoint"
  type        = bool
  default     = true
}

variable "endpoint_public_access" {
  description = "Enable public API server endpoint"
  type        = bool
  default     = true
}

variable "public_access_cidrs" {
  description = "List of CIDR blocks that can access the public API server endpoint"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "allowed_cidr_blocks" {
  description = "List of CIDR blocks allowed to access cluster"
  type        = list(string)
  default     = []
}

variable "enabled_cluster_log_types" {
  description = "List of control plane logging to enable"
  type        = list(string)
  default     = ["api", "audit", "authenticator", "controllerManager", "scheduler"]
}

variable "kms_key_arn" {
  description = "ARN of KMS key for envelope encryption"
  type        = string
  default     = ""
}

variable "node_group_key_name" {
  description = "EC2 Key Pair name for EKS node groups"
  type        = string
  default     = ""
}

variable "node_groups" {
  description = "Map of EKS node group configurations"
  type = map(object({
    capacity_type    = string
    instance_types   = list(string)
    ami_type         = string
    disk_size        = number
    desired_size     = number
    max_size         = number
    min_size         = number
    max_unavailable  = number
    tags             = map(string)
  }))
  default = {
    main = {
      capacity_type    = "ON_DEMAND"
      instance_types   = ["t3.medium"]
      ami_type         = "AL2_x86_64"
      disk_size        = 20
      desired_size     = 2
      max_size         = 4
      min_size         = 1
      max_unavailable  = 1
      tags             = {}
    }
  }
}

variable "cluster_addons" {
  description = "Map of cluster addon configurations"
  type = map(object({
    version                  = string
    resolve_conflicts        = string
    service_account_role_arn = string
  }))
  default = {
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
}

variable "common_tags" {
  description = "Common tags to apply to all resources"
  type        = map(string)
  default     = {}
}
