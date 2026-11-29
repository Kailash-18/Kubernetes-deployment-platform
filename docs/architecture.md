# Architecture

    Developer -> GitHub repository -> GitHub Actions -> GitHub Container Registry
                          |                                      |
                          +-> Argo CD -> Amazon EKS <- Application Load Balancer <- Client
    Terraform -> VPC, subnets, EKS cluster, and managed worker nodes

Terraform provisions a two-AZ VPC, public and private subnets, an EKS control plane, and managed worker nodes. GitHub Actions builds and publishes the API container. Kubernetes runs the API with health probes, resource bounds, pod security context, and autoscaling. An ALB Ingress routes external requests to the Service. Argo CD can reconcile the chart or manifests from Git.

Jenkins builds the image, runs API checks, publishes it to GHCR, updates the Deployment, and waits for rollout health. A failed rollout triggers kubectl rollout undo. Argo CD and Helm offer a separate GitOps deployment path; do not run direct Jenkins rollouts and Argo CD reconciliation against the same Deployment at the same time.

This is a demo architecture. Review identity, ingress TLS, monitoring, backup, network policies, and cost before a production deployment.
