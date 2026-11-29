pipeline {
  agent any
  options {
    timestamps()
    disableConcurrentBuilds()
  }
  environment {
    AWS_REGION = 'ap-south-1'
    EKS_CLUSTER = 'kubernetes-platform-demo'
    IMAGE = "ghcr.io/kailash-18/kubernetes-deployment-platform:${BUILD_NUMBER}"
  }
  stages {
    stage('Test') {
      steps {
        sh 'python3 -m venv .venv'
        sh '.venv/bin/pip install -r app/requirements.txt'
        sh '.venv/bin/python -m unittest discover -s tests -v'
      }
    }
    stage('Validate infrastructure') {
      steps {
        dir('terraform') {
          sh 'terraform fmt -check -recursive'
          sh 'terraform init -backend=false -input=false'
          sh 'terraform validate'
        }
      }
    }
    stage('Build') {
      steps {
        sh 'docker build --pull -t "$IMAGE" ./app'
      }
    }
    stage('Publish') {
      when { branch 'main' }
      steps {
        withCredentials([usernamePassword(
          credentialsId: 'ghcr-credentials',
          usernameVariable: 'GHCR_USER',
          passwordVariable: 'GHCR_TOKEN'
        )]) {
          sh 'printf "%s" "$GHCR_TOKEN" | docker login ghcr.io -u "$GHCR_USER" --password-stdin'
          sh 'docker push "$IMAGE"'
        }
      }
    }
    stage('Deploy and verify') {
      when { branch 'main' }
      steps {
        script {
          sh '''
            set -eu
            export KUBECONFIG="$WORKSPACE/.kubeconfig"
            aws eks update-kubeconfig --region "$AWS_REGION" --name "$EKS_CLUSTER" --kubeconfig "$KUBECONFIG"
            kubectl apply -f kubernetes/configmap.yaml
            kubectl apply -f kubernetes/service.yaml
            kubectl apply -f kubernetes/pdb.yaml
          '''
          def deploymentUpdated = false
          try {
            sh '''
              set -eu
              export KUBECONFIG="$WORKSPACE/.kubeconfig"
              sed "s|IMAGE_TAG_PLACEHOLDER|${BUILD_NUMBER}|g" kubernetes/deployment.yaml | kubectl apply -f -
            '''
            deploymentUpdated = true
            sh 'KUBECONFIG="$WORKSPACE/.kubeconfig" kubectl -n platform-demo rollout status deployment/platform-api --timeout=5m'
          } catch (err) {
            if (deploymentUpdated) {
              sh 'KUBECONFIG="$WORKSPACE/.kubeconfig" kubectl -n platform-demo rollout undo deployment/platform-api || true'
              sh 'KUBECONFIG="$WORKSPACE/.kubeconfig" kubectl -n platform-demo rollout status deployment/platform-api --timeout=5m || true'
            }
            throw err
          }
        }
      }
    }
  }
  post {
    always {
      sh 'docker logout ghcr.io || true'
      sh 'rm -f .kubeconfig'
    }
  }
}
