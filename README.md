# Kubernetes Deployment Platform

This project uses a Jenkins release pipeline for a containerized API on Amazon EKS. Terraform provisions the cluster; Jenkins tests, builds, publishes, deploys, verifies, and rolls back a failed release.

## Architecture

```mermaid
flowchart TB
    Source["GitHub repository"] -->|pull request or main| Jenkins["Jenkins: test, validate, build"]
    Jenkins -->|main: publish image| GHCR["GitHub Container Registry"]
    Jenkins -->|main: apply manifests and check rollout| Control["EKS API"]
    Terraform["Terraform"] -->|provisions| VPC["VPC: two availability zones"]
    Terraform -->|provisions| Control
    subgraph Cluster["Amazon EKS cluster"]
        Control -->|schedules| Nodes["Managed worker nodes in private subnets"]
        Nodes --> Pods["Two API pods"]
        Service["Internal ClusterIP Service"] -->|routes traffic| Pods
    end
    VPC -->|hosts nodes| Nodes
    GHCR -->|pods pull image| Pods
```

Terraform creates public and private subnets in two zones; EKS workers run in the private subnets. Jenkins uses an IAM role with edit access limited to the `platform-demo` namespace. Pods pull the image from GHCR. The Service is internal; there is no public load balancer. See [architecture details](docs/architecture.md) for access and network boundaries.

## Release pipeline

| Stage | Action |
| --- | --- |
| Test | Run API health and metrics checks |
| Validate | Check Terraform formatting and configuration |
| Build | Create a Docker image tagged with the Jenkins build number |
| Publish | Push the image to GitHub Container Registry |
| Deploy | Apply Kubernetes resources and update the image |
| Verify | Wait for healthy rollout; restore the previous revision on failure |

Jenkins tests, validates, and builds pull requests. It publishes and deploys only from `main`. The first release has no previous revision to restore.

## Project files

| Path | Contents |
| --- | --- |
| `terraform/` | VPC, EKS, worker nodes, and Jenkins access |
| `app/` and `tests/` | API, Dockerfile, and API checks |
| `kubernetes/` | Deployment, Service, ConfigMap, Namespace, and PodDisruptionBudget |
| `Jenkinsfile` | Release and rollback pipeline |
| `docs/` | [Architecture details](docs/architecture.md) and [Deployment doc](docs/deployment.md) |

## Start here

1. Set your EKS API CIDR and Jenkins IAM role in `terraform/terraform.tfvars`. Keep real account details and credentials out of commits.
2. Review `terraform plan`, then apply it in your AWS account.
3. Create the `platform-demo` namespace as cluster administrator.
4. Configure a Jenkins multibranch Pipeline with Docker, Python, Terraform, AWS CLI, kubectl, and a GHCR credential. Enable pull request discovery and GitHub webhooks.
5. Merge to `main` to run a release. See the [Deployment doc](docs/deployment.md) for commands and cleanup.

**Status:** This repository contains the implementation; it does not claim that AWS infrastructure or Jenkins has been deployed. EKS, EC2, NAT Gateway, and data transfer incur costs.
