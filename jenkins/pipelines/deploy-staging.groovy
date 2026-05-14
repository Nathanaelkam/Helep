// Deploy to Staging Pipeline
// Deploys HELEP to the staging environment

pipeline {
    agent any
    
    parameters {
        string(name: 'IMAGE_TAG', defaultValue: 'latest', description: 'Docker image tag to deploy')
        booleanParam(name: 'RUN_INTEGRATION_TESTS', defaultValue: true, description: 'Run integration tests after deployment')
    }
    
    environment {
        RELEASE_NAME = 'helep'
        NAMESPACE = 'helep'
        ENVIRONMENT = 'staging'
        KUBECONFIG = credentials('kubeconfig-staging')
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
                        --values ./helm/helep/values.yaml \
                        --set user-service.image.tag=${IMAGE_TAG} \
                        --set sos-service.image.tag=${IMAGE_TAG} \
                        --set dispatch-service.image.tag=${IMAGE_TAG} \
                        --set notification-service.image.tag=${IMAGE_TAG} \
                        --set analytics-service.image.tag=${IMAGE_TAG} \
                        --debug > /dev/null
                '''
            }
        }
        
        stage('Deploy to Staging') {
            steps {
                echo '🚀 Deploying to Staging...'
                script {
                    sh """
                        chmod +x jenkins/scripts/deploy-helm.sh
                        export IMAGE_TAG=${params.IMAGE_TAG}
                        export ENVIRONMENT=staging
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
            steps {
                echo '🧪 Running smoke tests...'
                script {
                    sh """
                        chmod +x jenkins/scripts/smoke-tests.sh
                        export NAMESPACE=${NAMESPACE}
                        ./jenkins/scripts/smoke-tests.sh
                    """
                }
            }
        }
        
        stage('Integration Tests') {
            when {
                expression { params.RUN_INTEGRATION_TESTS == true }
            }
            steps {
                echo '🧪 Running integration tests...'
                sh '''
                    echo "Integration tests would run here"
                    # Add your integration test commands
                '''
            }
        }
    }
    
    post {
        success {
            echo '✅ Deployment to Staging completed successfully!'
            slackSend(
                color: 'good',
                message: "✅ HELEP deployed to Staging: ${params.IMAGE_TAG}"
            )
        }
        failure {
            echo '❌ Deployment to Staging failed!'
            slackSend(
                color: 'danger',
                message: "❌ HELEP deployment to Staging failed: ${params.IMAGE_TAG}"
            )
        }
    }
}
