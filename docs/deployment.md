# Deployment guide

## Prerequisites

AWS CLI configured for an account with permissions to create VPC and EKS resources, Terraform 1.9+, kubectl, Docker, and Helm 3.

## Provision the cluster

From the terraform directory, first replace the example EKS API CIDR in terraform.tfvars with your current public IPv4 address followed by /32. The example address is reserved for documentation and will not allow your computer to connect.

    cp terraform.tfvars.example terraform.tfvars
    terraform init
    terraform fmt -check -recursive
    terraform validate
    terraform plan -out=tfplan
    terraform apply tfplan

The plan creates billable AWS resources. Review it and expected costs before applying. The sample uses one NAT Gateway to limit cost, creating a single-AZ egress dependency.

Use the Terraform output to configure kubectl:

    aws eks update-kubeconfig --region ap-south-1 --name cloud-native-platform-demo
    kubectl get nodes

## Jenkins delivery pipeline

Create a Jenkins multibranch Pipeline for this repository. The agent needs Docker, Python 3 with venv support, and kubectl. Add these Jenkins credentials:

- ghcr-credentials: GitHub username and a token permitted to publish packages.
- eks-kubeconfig: secret file containing a kubeconfig for this EKS cluster. The AWS identity used by kubectl must have EKS access.

Run the pipeline from the main branch. It builds the image, runs the API checks, publishes a build-number image to GHCR, applies Kubernetes manifests, updates the Deployment image, and waits for the rollout. If rollout status fails, it runs kubectl rollout undo. A previous healthy Deployment revision is needed for a useful rollback.

Set the GHCR package to public for unauthenticated cluster pulls, or configure a Kubernetes image pull secret for a private package. Do not store tokens or kubeconfig in this repository.

## GitHub Actions alternative

Push to main or run the Build and publish container workflow. It publishes a SHA-tagged image to GHCR. Make the package public for unauthenticated cluster pulls, or configure an image pull secret if private.

Update the image tag in kubernetes/deployment.yaml with the workflow SHA, then run:

    kubectl apply -f kubernetes/
    kubectl -n platform-demo get pods,service,ingress

The AWS Load Balancer Controller must be installed and configured before the ALB Ingress provisions a load balancer. Configure DNS and TLS separately before exposing a real service.

Install metrics-server if it is not already available in the cluster; Kubernetes HPA uses it to read pod resource metrics.

## Helm, GitOps, and monitoring

Install the chart directly with Helm:

    helm upgrade --install platform-api charts/platform --namespace platform-demo --create-namespace --set image.tag=<workflow-sha>

For GitOps, install Argo CD and apply argocd/application.yaml. The Argo CD path uses the Helm chart and should not manage the same Deployment while Jenkins is performing direct rollouts. For metrics, install the Prometheus Operator stack using the values file:

    helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
    helm repo update
    helm upgrade --install monitoring prometheus-community/kube-prometheus-stack --namespace monitoring --create-namespace -f observability/kube-prometheus-stack-values.yaml

The API's /metrics endpoint exposes request counters and latency histograms. The chart's ServiceMonitor is enabled by default and selects the monitoring release label. If you change the Helm release name, update charts/platform/values.yaml accordingly.

## Cleanup

From terraform:

    terraform destroy

Check AWS for retained load balancers, images, and other resources after teardown. Terraform state contains infrastructure metadata; keep it private and use a secured remote backend for team work.
