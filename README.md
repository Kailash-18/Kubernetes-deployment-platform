# Kubernetes Deployment Platform

A Jenkins delivery pipeline for building, testing, and publishing a containerized API, then rolling it out to Kubernetes with automatic rollback on a failed rollout. Terraform provisions a repeatable AWS VPC and EKS cluster. Helm and Argo CD provide an alternative GitOps path.

> This demo creates real AWS resources that incur charges. Review the Terraform plan and AWS pricing before applying it.

## Included

- Terraform modules for a two-AZ VPC and Amazon EKS managed node group.
- Flask API with health endpoints and a non-root Docker image.
- Kubernetes manifests for Deployment, Service, Ingress, HPA, probes, and pod security.
- Jenkins stages for build, API tests, GHCR publishing, Kubernetes rollout, and rollback on failure.
- GitHub Actions workflows for container publishing and Terraform validation.
- Helm chart and Argo CD Application for GitOps deployment.
- Prometheus metrics endpoint and ServiceMonitor for Prometheus Operator discovery.
- Grafana and Prometheus stack configuration under observability.

## Repository layout

- app: API source and Dockerfile
- tests: API endpoint checks run by Jenkins
- terraform: VPC and EKS infrastructure
- kubernetes: deployment YAML
- .github/workflows: build and infrastructure checks
- charts/platform: Helm chart
- argocd: GitOps Application
- observability: Prometheus and Grafana chart settings
- docs: architecture and deployment notes

## Quick start

1. Review docs/deployment.md and install the listed tools.
2. Copy terraform/terraform.tfvars.example to terraform/terraform.tfvars, replace the example EKS API CIDR with your own public IP /32, and adjust region and node sizing.
3. From terraform, run terraform init, terraform plan, inspect the resources, then terraform apply.
4. Configure kubectl with the command printed by Terraform.
5. Run the Jenkins pipeline on main to build, test, publish and roll out the API. Alternatively, push to main to build a SHA-tagged image with GitHub Actions, then promote its tag in the Helm chart.
6. Install AWS Load Balancer Controller before applying the Ingress. Install Argo CD and the Prometheus Operator if using GitOps and monitoring.

## GitOps and monitoring

Install Argo CD, then apply argocd/application.yaml. The Application follows charts/platform from the main branch. Install kube-prometheus-stack with observability/kube-prometheus-stack-values.yaml, then deploy the Helm chart; its ServiceMonitor scrapes the API metrics endpoint. Choose the Jenkins rollout path or the Argo CD reconciliation path for a deployment, since Argo CD will revert direct image changes made by Jenkins.

## Security notes

- Never commit Terraform state, terraform.tfvars, cloud credentials, registry tokens, or Kubernetes secrets.
- EKS API access is identity-controlled; review public endpoint exposure and security groups for your account.
- The sample Ingress does not configure TLS. Add DNS and HTTPS before a public deployment.
- The NetworkPolicy example requires a CNI that enforces Kubernetes NetworkPolicy.
- Use a secured remote Terraform backend with state locking for team use.

## Cost and cleanup

EKS, worker nodes, NAT Gateway, load balancers, and data transfer can incur charges. One NAT gateway is configured to reduce demo cost, at the cost of multi-AZ egress resilience. Remove infrastructure with terraform destroy and check AWS for remaining billable resources.

## License

MIT. See LICENSE.
