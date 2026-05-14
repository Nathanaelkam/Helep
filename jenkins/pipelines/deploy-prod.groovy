// Deploy to Production Pipeline
// Deploys HELEP to the production environment with manual approval

pipeline {
    agent any
    
    parameters {
        string(name: 'IMAGE_TAG', defaultValue: '', description: 'Docker image tag to deploy (required)')
        booleanParam(name: 'RUN_SMOKE_TESTS', defaultValue: true, description: 'Run smoke tests after deployment')
    }
    
    environment {
        RELEASE_NAME = 'helep'
        NAMESPACE = 'helep'
        ENVIRONMENT = 'prod'
        KUBECONFIG = credentials('kubeconfig-prod')
    }
    
    stages {
        stage('Validate Parameters') {
            steps {
                script {
                    if (params.IMAGE_TAG == '') {
                        error('IMAGE_TAG parameter is required for production deployment')
                    }
                }
            }
        }
        
        stage('Checkout') {
            steps {
                echo '📥 Checking out code...'
                checkout scm
            }
        }
        
        stage('Approval') {
            steps {
                script {
                    echo '⏸️  Waiting for approval...'
                    input message: "Deploy ${params.IMAGE_TAG} to Production?", 
                          ok: 'Deploy',
                          submitter: 'admin,devops'
                }
            }
        }
        
        stage('Backup Current State') {
            steps {
                echo '💾 Backing up current deployment...'
                sh '''
                    mkdir -p backups
                    kubectl get all -n ${NAMESPACE} -o yaml > backups/backup-$(date +%Y%m%d-%H%M%S).yaml
                    helm get values ${RELEASE_NAME} -n ${NAMESPACE} > backups/values-$(date +%Y%m%d-%H%M%S).yaml
                '''
            }
        }
        
        stage('Validate Helm Chart') {
            steps {
                echo '🔍 Validating Helm chart...'
                sh '''
                    helm lint ./helm/helep
                    helm template ${RELEASE_NAME} ./helm/helep \
                        --namespace ${NAMESPACE} \
                        --values ./helm/helep/values-prod.yaml \
                        --set user-service.image.tag=${IMAGE_TAG} \
                        --set sos-service.image.tag=${IMAGE_TAG} \
                        --set dispatch-service.image.tag=${IMAGE_TAG} \
                        --set notification-service.image.tag=${IMAGE_TAG} \
                        --set analytics-service.image.tag=${IMAGE_TAG} \
                        --debug > /dev/null
                '''
            }
        }
        
        stage('Deploy to Production') {
            steps {
                echo '🚀 Deploying to Production...'
                script {
                    sh """
                        chmod +x jenkins/scripts/deploy-helm.sh
                        export IMAGE_TAG=${params.IMAGE_TAG}
                        export ENVIRONMENT=prod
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
                        --timeout=10m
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
                        export NAMESPACE=${NAMESPACE}
                        ./jenkins/scripts/smoke-tests.sh
                    """
                }
            }
        }
        
        stage('Create Release Tag') {
            steps {
                echo '🏷️  Creating release tag...'
                sh '''
                    git tag -a "release-${IMAGE_TAG}-$(date +%Y%m%d-%H%M%S)" \
                        -m "Production release: ${IMAGE_TAG}"
                    git push origin --tags || true
                '''
            }
        }
    }
    
    post {
        success {
            echo '✅ Production deployment completed successfully!'
            slackSend(
                color: 'good',
                message: "✅ HELEP deployed to Production: ${params.IMAGE_TAG}\n" +
                         "Deployed by: ${env.BUILD_USER}\n" +
                         "Build: ${env.BUILD_URL}"
            )
        }
        failure {
            echo '❌ Production deployment failed!'
            slackSend(
                color: 'danger',
                message: "❌ HELEP deployment to Production FAILED: ${params.IMAGE_TAG}\n" +
                         "Build: ${env.BUILD_URL}\n" +
                         "Action required: Check logs and consider rollback"
            )
            
            // Optionally trigger rollback
            input message: 'Deployment failed. Rollback to previous version?', 
                  ok: 'Rollback'
            
            sh '''
                echo "Rolling back to previous version..."
                helm rollback ${RELEASE_NAME} -n ${NAMESPACE}
            '''
        }
        always {
            // Archive backup
            archiveArtifacts artifacts: 'backups/*.yaml', allowEmptyArchive: true
        }
    }
}
