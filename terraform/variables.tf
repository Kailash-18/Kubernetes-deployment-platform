variable "aws_region" {
  description = "AWS region for the platform."
  type        = string
  default     = "ap-south-1"
}
variable "project_name" {
  description = "Resource naming prefix."
  type        = string
  default     = "kubernetes-platform"
}
variable "environment" {
  description = "Environment name."
  type        = string
  default     = "demo"
}
variable "kubernetes_version" {
  description = "EKS Kubernetes minor version supported by the selected region."
  type        = string
  default     = "1.35"
}
variable "vpc_cidr" {
  description = "CIDR block for the VPC."
  type        = string
  default     = "10.20.0.0/16"
}
variable "cluster_endpoint_public_access_cidrs" {
  description = "Public IPv4 CIDRs allowed to reach the EKS API endpoint. Replace the documentation-only default with your public IP /32."
  type        = list(string)
  default     = ["203.0.113.10/32"]
}
variable "node_instance_types" {
  description = "EC2 instance types for the managed node group."
  type        = list(string)
  default     = ["t3.medium"]
}
variable "node_min_size" {
  type    = number
  default = 2
}
variable "node_desired_size" {
  type    = number
  default = 2
}
variable "node_max_size" {
  type    = number
  default = 3
}

variable "jenkins_role_arn" {
  description = "IAM role assumed by the Jenkins agent. When set, it gets edit access only in platform-demo."
  type        = string
  default     = null
}
