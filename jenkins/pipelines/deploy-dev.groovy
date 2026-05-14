// Deploy to Development Pipeline
// Deploys HELEP to the development environment

pipeline {
    agent any
    
    parameters {
        string(name: 'IMAGE_TAG', defaultValue: 'latest', description: 'Docker image tag to deploy')
        booleanParam(name: 'RUN_SMOKE_TESTS', defaultValue: true, description: 'Run smoke tests after deployment')
    }
    
    environment {
        RELEASE_NAME = 'helep'
        NAMESPACE = 'helep'
        ENVIRONMENT = 'dev'
        KUBECONFIG = credentials('kubeconfig-dev')
    }
    
    stages {
        stage('Checkout') {
            steps {
                echo '📥 Checking out code...'
                checkout scm
            }
        }
        
        stage('Validate Helm Chart') {
            steps {
                echo '🔍 Validating Helm chart...'
                sh '''
                    helm lint ./helm/helep
                    helm template ${RELEASE_NAME} ./helm/helep \
                        --namespace ${NAMESPACE} \
                        --values ./helm/helep/values-dev.yaml \
                        --set user-service.image.tag=${IMAGE_TAG} \
                        --set sos-service.image.tag=${IMAGE_TAG} \
                        --set dispatch-service.image.tag=${IMAGE_TAG} \
                        --set notification-service.image.tag=${IMAGE_TAG} \
                        --set analytics-service.image.tag=${IMAGE_TAG} \
                        --debug > /dev/null
                '''
            }
        }
        
        stage('Deploy to Dev') {
            steps {
                echo '🚀 Deploying to Development...'
                script {
                    sh """
                        chmod +x jenkins/scripts/deploy-helm.sh
                        export IMAGE_TAG=${params.IMAGE_TAG}
                        ./jenkins/scripts/deploy-helm.sh
                    """
                }
            }
        }
        
        stage('Verify Deployment') {
            steps {
                echo '✅ Verifying deployment...'
                sh '''
                    kubectl get pods -n ${NAMESPACE}
                    kubectl get services -n ${NAMESPACE}
                    kubectl get ingress -n ${NAMESPACE}
                    
                    # Check pod status
                    kubectl wait --for=condition=ready pod \
                        -l app.kubernetes.io/instance=${RELEASE_NAME} \
                        -n ${NAMESPACE} \
                        --timeout=5m
                '''
            }
        }
        
        stage('Smoke Tests') {
            when {
                expression { params.RUN_SMOKE_TESTS == true }
            }
            steps {
                echo '🧪 Running smoke tests...'
                script {
                    sh """
                        chmod +x jenkins/scripts/smoke-tests.sh
                        ./jenkins/scripts/smoke-tests.sh
                    """
                }
            }
        }
    }
    
    post {
        success {
            echo '✅ Deployment to Development completed successfully!'
            slackSend(
                color: 'good',
                message: "✅ HELEP deployed to Development: ${params.IMAGE_TAG}"
            )
        }
        failure {
            echo '❌ Deployment to Development failed!'
            slackSend(
                color: 'danger',
                message: "❌ HELEP deployment to Development failed: ${params.IMAGE_TAG}"
            )
        }
    }
}
