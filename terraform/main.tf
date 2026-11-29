data "aws_availability_zones" "available" {
  state = "available"
}
locals {
  azs = slice(data.aws_availability_zones.available.names, 0, 2)
  common_tags = {
    Project     = var.project_name
    Environment = var.environment
  }
}
module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "6.7.3"
  name    = "${var.project_name}-${var.environment}"
  cidr    = var.vpc_cidr
  azs     = local.azs

  public_subnets  = [for index, az in local.azs : cidrsubnet(var.vpc_cidr, 4, index)]
  private_subnets = [for index, az in local.azs : cidrsubnet(var.vpc_cidr, 4, index + 4)]

  enable_nat_gateway     = true
  single_nat_gateway     = true
  one_nat_gateway_per_az = false
  public_subnet_tags = {
    "kubernetes.io/role/elb" = "1"
  }
  private_subnet_tags = {
    "kubernetes.io/role/internal-elb" = "1"
  }
  tags = local.common_tags
}
module "eks" {
  source             = "terraform-aws-modules/eks/aws"
  version            = "21.29.0"
  name               = "${var.project_name}-${var.environment}"
  kubernetes_version = var.kubernetes_version
  vpc_id             = module.vpc.vpc_id
  subnet_ids         = module.vpc.private_subnets

  endpoint_public_access                   = true
  endpoint_private_access                  = true
  endpoint_public_access_cidrs             = var.cluster_endpoint_public_access_cidrs
  enable_cluster_creator_admin_permissions = true

  access_entries = var.jenkins_role_arn == null ? {} : {
    jenkins = {
      principal_arn = var.jenkins_role_arn
      policy_associations = {
        deploy = {
          policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSEditPolicy"
          access_scope = {
            type       = "namespace"
            namespaces = ["platform-demo"]
          }
        }
      }
    }
  }

  eks_managed_node_groups = {
    general = {
      name           = "general"
      instance_types = var.node_instance_types
      min_size       = var.node_min_size
      max_size       = var.node_max_size
      desired_size   = var.node_desired_size
      capacity_type  = "ON_DEMAND"
    }
  }
  tags = local.common_tags
}
