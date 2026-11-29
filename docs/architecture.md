# Architecture and operating model

## Component responsibilities

| Component | Role |
| --- | --- |
| GitHub | Stores the application, infrastructure, and deployment manifests; pull requests and `main` trigger Jenkins |
| Jenkins | Runs tests, validates Terraform, builds the image, and deploys releases from `main` |
| GHCR | Stores the versioned container image that Kubernetes pods pull |
| Terraform | Provisions the VPC, EKS cluster, managed nodes, and optional Jenkins EKS access entry |
| EKS | Schedules two API pods on private worker nodes and exposes them through an internal ClusterIP Service |

Jenkins is the deployment controller. A Git merge does not directly change the cluster: Jenkins builds and publishes an image, applies the manifests, and checks the rollout.

## Infrastructure

Terraform provisions two public and two private subnets across separate availability zones. The EKS managed node group runs in the private subnets. One NAT Gateway provides outbound access for the demo; it is a single-zone egress dependency. The EKS API accepts public access only from the configured CIDR and private access from the VPC.

The cluster creator is the bootstrap administrator. If `jenkins_role_arn` is set, Terraform creates an EKS access entry with AmazonEKSEditPolicy scoped to `platform-demo`. A cluster administrator creates that namespace once. The Jenkins agent should use the IAM role and have network access to the EKS API.

## Release sequence

1. Jenkins checks pull requests with API tests, Terraform formatting and validation, and a container build.
2. Jenkins on `main` runs the same checks and builds a container tagged with its build number.
3. Jenkins authenticates to GHCR using a credential stored in Jenkins and publishes the image.
4. Jenkins obtains EKS authentication through AWS CLI using its IAM role.
5. Jenkins applies namespaced resources, renders the image tag into the Deployment, and waits for rollout health.
6. If rollout fails, Jenkins asks Kubernetes to return to the previous Deployment revision and marks the build failed.

The first deployment has no previous healthy revision to restore. Rollback covers subsequent releases. Image tags should not be overwritten; Kubernetes retains three Deployment revisions.

## Runtime and limits

The API exposes `/`, `/health/live`, `/health/ready`, and `/metrics`. Kubernetes runs two replicas with readiness and liveness probes, resource limits, and a PodDisruptionBudget. The Service remains internal. Prometheus can scrape `/metrics` if monitoring is added later.

No AWS keys, GitHub tokens, kubeconfig, or Terraform state belong in Git. The Jenkins credential store holds the GHCR token; its IAM role supplies AWS credentials. Restrict the EKS API CIDR to your address. For team use, configure encrypted remote Terraform state with locking. This implementation does not provision a public load balancer, DNS, TLS, Prometheus, or Jenkins itself.
