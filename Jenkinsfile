pipeline {
  agent any
  options { timestamps() }
  stages {
    stage('Build image') {
      steps {
        dir('app') {
          sh 'docker build -t kubernetes-deployment-platform:${BUILD_NUMBER} .'
        }
      }
    }
    stage('Test API') {
      steps {
        sh 'python3 -m venv .venv'
        sh '.venv/bin/pip install -r app/requirements.txt'
        sh '.venv/bin/python -m unittest discover -s tests -v'
      }
    }
    stage('Publish image') {
      when { branch 'main' }
      steps {
        withCredentials([usernamePassword(credentialsId: 'ghcr-credentials', usernameVariable: 'GHCR_USER', passwordVariable: 'GHCR_TOKEN')]) {
          sh 'echo "$GHCR_TOKEN" | docker login ghcr.io -u "$GHCR_USER" --password-stdin'
          sh 'OWNER_LOWER=$(printf "%s" "$GHCR_USER" | tr "[:upper:]" "[:lower:]"); docker tag kubernetes-deployment-platform:${BUILD_NUMBER} ghcr.io/$OWNER_LOWER/kubernetes-deployment-platform:${BUILD_NUMBER}'
          sh 'OWNER_LOWER=$(printf "%s" "$GHCR_USER" | tr "[:upper:]" "[:lower:]"); docker push ghcr.io/$OWNER_LOWER/kubernetes-deployment-platform:${BUILD_NUMBER}'
          sh 'docker logout ghcr.io'
        }
      }
    }
    stage('Deploy and verify') {
      when { branch 'main' }
      steps {
        withCredentials([file(credentialsId: 'eks-kubeconfig', variable: 'KUBECONFIG'), usernamePassword(credentialsId: 'ghcr-credentials', usernameVariable: 'GHCR_USER', passwordVariable: 'GHCR_TOKEN')]) {
          script {
            try {
              sh 'kubectl apply -f kubernetes/namespace.yaml'
              sh 'kubectl apply -f kubernetes/'
              sh 'OWNER_LOWER=$(printf "%s" "$GHCR_USER" | tr "[:upper:]" "[:lower:]"); kubectl -n platform-demo set image deployment/platform-api api=ghcr.io/$OWNER_LOWER/kubernetes-deployment-platform:${BUILD_NUMBER}'
              sh 'kubectl -n platform-demo rollout status deployment/platform-api --timeout=5m'
            } catch (err) {
              sh 'kubectl -n platform-demo rollout undo deployment/platform-api || true'
              throw err
            }
          }
        }
      }
    }
  }
}
