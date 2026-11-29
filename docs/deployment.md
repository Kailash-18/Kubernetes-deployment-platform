# Deployment runbook

## 1. Prepare AWS

Install Terraform 1.9+, AWS CLI, and kubectl. Use an AWS identity that can create VPC and EKS resources. Create an IAM role for the Jenkins agent with permission to describe the cluster and obtain EKS authentication. Place the agent where it can reach the EKS API, preferably inside the VPC.

Edit `terraform/terraform.tfvars` locally. Do not commit real account details or credentials. Replace the documentation-only `203.0.113.10/32` CIDR with your public IPv4 address/32. Set `jenkins_role_arn` to the IAM role ARN. Adjust region and node sizes.

From `terraform/`:

```bash
terraform init
terraform fmt -check -recursive
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
```

Review the plan and AWS cost before applying. Use an encrypted remote backend with locking for team environments. As cluster creator, configure kubectl with the Terraform output and create the namespace once:

```bash
kubectl apply -f kubernetes/namespace.yaml
```

## 2. Configure Jenkins

Create a multibranch Pipeline for this repository with pull request discovery and GitHub webhooks. The agent needs Docker, Python 3 and venv, Terraform, AWS CLI, and kubectl. It uses the IAM role set in Terraform. Add a Jenkins username/password credential called `ghcr-credentials` with your GitHub username and package-write token. Keep the token in Jenkins.

The Jenkinsfile defaults to `ap-south-1` and `kubernetes-platform-demo`. Change these if you changed Terraform variables. Make the GHCR package readable by the cluster: publish it publicly or configure a Kubernetes image pull secret on the Deployment.

## 3. Release and inspect

Jenkins tests, validates Terraform, and builds on pull requests. On `main`, Jenkins also publishes a uniquely tagged image, applies Kubernetes resources, and waits up to five minutes for rollout health. It marks a failed rollout as failed even if rollback succeeds.

```bash
kubectl -n platform-demo get deployment,pods,service,pdb
kubectl -n platform-demo rollout history deployment/platform-api
kubectl -n platform-demo port-forward service/platform-api 8080:80
```

Visit `http://localhost:8080/` while port forwarding. The Service stays internal.

## 4. Recover and clean up

A manual rollback after a previous healthy release:

```bash
kubectl -n platform-demo rollout undo deployment/platform-api
kubectl -n platform-demo rollout status deployment/platform-api
```

Delete the workload, then run `terraform destroy` from `terraform/`. Check AWS for remaining billable resources. GHCR images remain until removed separately.
