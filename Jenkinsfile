// HELEP CI/CD Pipeline - Declarative Jenkinsfile
// This pipeline builds, tests, and deploys the HELEP microservices

pipeline {
    agent any
    
    environment {
        // Docker Registry
        DOCKER_REGISTRY = 'docker.io'
        DOCKER_CREDENTIALS_ID = 'docker-hub-credentials'
        DOCKER_USERNAME = credentials('docker-username')
        
        // Image names
        USER_SERVICE_IMAGE = "${DOCKER_USERNAME}/helep-user-service"
        SOS_SERVICE_IMAGE = "${DOCKER_USERNAME}/helep-sos-service"
        DISPATCH_SERVICE_IMAGE = "${DOCKER_USERNAME}/helep-dispatch-service"
        NOTIFICATION_SERVICE_IMAGE = "${DOCKER_USERNAME}/helep-notification-service"
        ANALYTICS_SERVICE_IMAGE = "${DOCKER_USERNAME}/helep-analytics-service"
        
        // Image tag (use commit SHA or branch name)
        IMAGE_TAG = "${env.GIT_COMMIT.take(7)}"
        
        // Kubernetes
        KUBECONFIG_DEV = credentials('kubeconfig-dev')
        KUBECONFIG_STAGING = credentials('kubeconfig-staging')
        KUBECONFIG_PROD = credentials('kubeconfig-prod')
        
        // Helm
        HELM_RELEASE_NAME = 'helep'
        HELM_CHART_PATH = './helm/helep'
    }
    
    options {
        buildDiscarder(logRotator(numToKeepStr: '10'))
        timestamps()
        timeout(time: 1, unit: 'HOURS')
    }
    
    stages {
        stage('Checkout') {
            steps {
                echo '📥 Checking out code...'
                checkout scm
                sh 'git rev-parse --short HEAD > .git/commit-id'
                script {
                    env.GIT_COMMIT_SHORT = readFile('.git/commit-id').trim()
                }
            }
        }
        
        stage('Setup') {
            steps {
                echo '🔧 Setting up environment...'
                sh '''
                    python3 --version
                    docker --version
                    kubectl version --client
                    helm version
                '''
            }
        }
        
        stage('Lint & Code Quality') {
            parallel {
                stage('Python Lint') {
                    steps {
                        echo '🔍 Running Python linters...'
                        sh '''
                            cd services/user-service
                            pip install flake8 black pylint
                            flake8 app/ --max-line-length=120 || true
                            black --check app/ || true
                        '''
                    }
                }
                
                stage('Helm Lint') {
                    steps {
                        echo '🔍 Linting Helm charts...'
                        sh '''
                            helm lint ${HELM_CHART_PATH}
                        '''
                    }
                }
            }
        }
        
        stage('Unit Tests') {
            steps {
                echo '🧪 Running unit tests...'
                sh '''
                    cd services/user-service
                    pip install -r requirements.txt
                    pip install pytest pytest-cov pytest-asyncio
                    pytest tests/ --cov=app --cov-report=xml --cov-report=html || true
                '''
            }
            post {
                always {
                    // Publish test results
                    junit '**/test-results/*.xml' allowEmptyResults: true
                    // Publish coverage report
                    publishHTML([
                        reportDir: 'services/user-service/htmlcov',
                        reportFiles: 'index.html',
                        reportName: 'Coverage Report'
                    ])
                }
            }
        }
        
        stage('Security Scan') {
            parallel {
                stage('Dependency Check') {
                    steps {
                        echo '🔒 Scanning dependencies...'
                        sh '''
                            pip install safety
                            cd services/user-service
                            safety check -r requirements.txt || true
                        '''
                    }
                }
                
                stage('Code Security') {
                    steps {
                        echo '🔒 Scanning code for security issues...'
                        sh '''
                            pip install bandit
                            cd services/user-service
                            bandit -r app/ -f json -o bandit-report.json || true
                        '''
                    }
                }
            }
        }
        
        stage('Build Docker Images') {
            steps {
                echo '🐳 Building Docker images...'
                script {
                    docker.withRegistry("https://${DOCKER_REGISTRY}", DOCKER_CREDENTIALS_ID) {
                        // Build all services
                        def services = [
                            'user-service',
                            'sos-service',
                            'dispatch-service',
                            'notification-service',
                            'analytics-service'
                        ]
                        
                        services.each { service ->
                            echo "Building ${service}..."
                            def image = docker.build(
                                "${DOCKER_USERNAME}/helep-${service}:${IMAGE_TAG}",
                                "-f services/${service}/Dockerfile services/${service}"
                            )
                            
                            // Tag as latest if on main branch
                            if (env.BRANCH_NAME == 'main') {
                                image.tag('latest')
                            }
                        }
                    }
                }
            }
        }
        
        stage('Scan Docker Images') {
            steps {
                echo '🔍 Scanning Docker images for vulnerabilities...'
                sh '''
                    # Install Trivy if not available
                    which trivy || (
                        wget -qO - https://aquasecurity.github.io/trivy-repo/deb/public.key | sudo apt-key add -
                        echo "deb https://aquasecurity.github.io/trivy-repo/deb $(lsb_release -sc) main" | sudo tee -a /etc/apt/sources.list.d/trivy.list
                        sudo apt-get update
                        sudo apt-get install trivy
                    )
                    
                    # Scan images
                    trivy image ${USER_SERVICE_IMAGE}:${IMAGE_TAG} || true
                '''
            }
        }
        
        stage('Push Docker Images') {
            when {
                anyOf {
                    branch 'main'
                    branch 'develop'
                    tag pattern: "v\\d+\\.\\d+\\.\\d+", comparator: "REGEXP"
                }
            }
            steps {
                echo '📤 Pushing Docker images to registry...'
                script {
                    docker.withRegistry("https://${DOCKER_REGISTRY}", DOCKER_CREDENTIALS_ID) {
                        def services = [
                            'user-service',
                            'sos-service',
                            'dispatch-service',
                            'notification-service',
                            'analytics-service'
                        ]
                        
                        services.each { service ->
                            echo "Pushing ${service}..."
                            sh """
                                docker push ${DOCKER_USERNAME}/helep-${service}:${IMAGE_TAG}
                            """
                            
                            if (env.BRANCH_NAME == 'main') {
                                sh """
                                    docker push ${DOCKER_USERNAME}/helep-${service}:latest
                                """
                            }
                        }
                    }
                }
            }
        }
        
        stage('Deploy to Development') {
            when {
                branch 'main'
            }
            steps {
                echo '🚀 Deploying to Development environment...'
                sh '''
                    export KUBECONFIG=${KUBECONFIG_DEV}
                    
                    helm upgrade --install ${HELM_RELEASE_NAME} ${HELM_CHART_PATH} \
                        --namespace helep \
                        --create-namespace \
                        --values ${HELM_CHART_PATH}/values-dev.yaml \
                        --set user-service.image.tag=${IMAGE_TAG} \
                        --set sos-service.image.tag=${IMAGE_TAG} \
                        --set dispatch-service.image.tag=${IMAGE_TAG} \
                        --set notification-service.image.tag=${IMAGE_TAG} \
                        --set analytics-service.image.tag=${IMAGE_TAG} \
                        --wait \
                        --timeout 10m
                    
                    # Wait for rollout
                    kubectl rollout status deployment/user-service -n helep --timeout=5m
                    kubectl rollout status deployment/sos-service -n helep --timeout=5m
                    kubectl rollout status deployment/dispatch-service -n helep --timeout=5m
                    kubectl rollout status deployment/notification-service -n helep --timeout=5m
                    kubectl rollout status deployment/analytics-service -n helep --timeout=5m
                '''
            }
        }
        
        stage('Smoke Tests - Dev') {
            when {
                branch 'main'
            }
            steps {
                echo '🧪 Running smoke tests on Development...'
                sh '''
                    export KUBECONFIG=${KUBECONFIG_DEV}
                    
                    # Get ingress IP
                    INGRESS_IP=$(kubectl get ingress helep-ingress -n helep -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
                    
                    # Test health endpoints
                    curl -f http://${INGRESS_IP}/api/users/healthz || exit 1
                    curl -f http://${INGRESS_IP}/api/sos/healthz || exit 1
                    curl -f http://${INGRESS_IP}/api/dispatch/healthz || exit 1
                    curl -f http://${INGRESS_IP}/api/notifications/healthz || exit 1
                    curl -f http://${INGRESS_IP}/api/analytics/healthz || exit 1
                    
                    echo "✅ All smoke tests passed!"
                '''
            }
        }
        
        stage('Deploy to Staging') {
            when {
                branch 'staging'
            }
            steps {
                echo '🚀 Deploying to Staging environment...'
                sh '''
                    export KUBECONFIG=${KUBECONFIG_STAGING}
                    
                    helm upgrade --install ${HELM_RELEASE_NAME} ${HELM_CHART_PATH} \
                        --namespace helep \
                        --create-namespace \
                        --values ${HELM_CHART_PATH}/values.yaml \
                        --set user-service.image.tag=${IMAGE_TAG} \
                        --set sos-service.image.tag=${IMAGE_TAG} \
                        --set dispatch-service.image.tag=${IMAGE_TAG} \
                        --set notification-service.image.tag=${IMAGE_TAG} \
                        --set analytics-service.image.tag=${IMAGE_TAG} \
                        --wait \
                        --timeout 10m
                '''
            }
        }
        
        stage('Deploy to Production') {
            when {
                tag pattern: "v\\d+\\.\\d+\\.\\d+", comparator: "REGEXP"
            }
            steps {
                echo '🚀 Deploying to Production environment...'
                input message: 'Deploy to Production?', ok: 'Deploy'
                
                sh '''
                    export KUBECONFIG=${KUBECONFIG_PROD}
                    
                    helm upgrade --install ${HELM_RELEASE_NAME} ${HELM_CHART_PATH} \
                        --namespace helep \
                        --create-namespace \
                        --values ${HELM_CHART_PATH}/values-prod.yaml \
                        --set user-service.image.tag=${TAG_NAME} \
                        --set sos-service.image.tag=${TAG_NAME} \
                        --set dispatch-service.image.tag=${TAG_NAME} \
                        --set notification-service.image.tag=${TAG_NAME} \
                        --set analytics-service.image.tag=${TAG_NAME} \
                        --wait \
                        --timeout 15m
                '''
            }
        }
        
        stage('Smoke Tests - Prod') {
            when {
                tag pattern: "v\\d+\\.\\d+\\.\\d+", comparator: "REGEXP"
            }
            steps {
                echo '🧪 Running smoke tests on Production...'
                sh '''
                    export KUBECONFIG=${KUBECONFIG_PROD}
                    
                    # Run smoke tests
                    ./jenkins/scripts/smoke-tests.sh
                '''
            }
        }
    }
    
    post {
        success {
            echo '✅ Pipeline completed successfully!'
            // Send notification
            script {
                if (env.BRANCH_NAME == 'main' || env.TAG_NAME) {
                    slackSend(
                        color: 'good',
                        message: "✅ HELEP Pipeline SUCCESS: ${env.JOB_NAME} #${env.BUILD_NUMBER} (<${env.BUILD_URL}|Open>)"
                    )
                }
            }
        }
        
        failure {
            echo '❌ Pipeline failed!'
            // Send notification
            slackSend(
                color: 'danger',
                message: "❌ HELEP Pipeline FAILED: ${env.JOB_NAME} #${env.BUILD_NUMBER} (<${env.BUILD_URL}|Open>)"
            )
        }
        
        always {
            echo '🧹 Cleaning up...'
            // Clean up Docker images
            sh '''
                docker system prune -f || true
            '''
            
            // Archive artifacts
            archiveArtifacts artifacts: '**/test-results/*.xml', allowEmptyArchive: true
            archiveArtifacts artifacts: '**/bandit-report.json', allowEmptyArchive: true
        }
    }
}
