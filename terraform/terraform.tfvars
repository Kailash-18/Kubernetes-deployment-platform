# Replace the documentation CIDR and set the Jenkins IAM role before deploying.
aws_region                           = "ap-south-1"
project_name                         = "kubernetes-platform"
environment                          = "demo"
kubernetes_version                   = "1.35"
cluster_endpoint_public_access_cidrs = ["203.0.113.10/32"] # replace with your public IP /32
node_instance_types                  = ["t3.medium"]
node_min_size                        = 2
node_desired_size                    = 2
node_max_size                        = 3
# jenkins_role_arn  = "arn:aws:iam::123456789012:role/jenkins-eks-deployer"
