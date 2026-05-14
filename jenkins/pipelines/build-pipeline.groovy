// Build Pipeline - Builds Docker images for all services
// This pipeline can be triggered independently or as part of the main pipeline

pipeline {
    agent any
    
    parameters {
        string(name: 'IMAGE_TAG', defaultValue: 'latest', description: 'Docker image tag')
        string(name: 'DOCKER_USERNAME', defaultValue: 'helep', description: 'Docker Hub username')
        booleanParam(name: 'PUSH_IMAGES', defaultValue: true, description: 'Push images to registry')
    }
    
    environment {
        DOCKER_REGISTRY = 'docker.io'
        DOCKER_CREDENTIALS_ID = 'docker-hub-credentials'
    }
    
    stages {
        stage('Checkout') {
            steps {
                echo '📥 Checking out code...'
                checkout scm
            }
        }
        
        stage('Build Images') {
            steps {
                echo '🐳 Building Docker images...'
                script {
                    sh """
                        chmod +x jenkins/scripts/build-images.sh
                        ./jenkins/scripts/build-images.sh ${params.IMAGE_TAG}
                    """
                }
            }
        }
        
        stage('Scan Images') {
            steps {
                echo '🔍 Scanning images for vulnerabilities...'
                script {
                    def services = [
                        'user-service',
                        'sos-service',
                        'dispatch-service',
                        'notification-service',
                        'analytics-service'
                    ]
                    
                    services.each { service ->
                        sh """
                            trivy image ${params.DOCKER_USERNAME}/helep-${service}:${params.IMAGE_TAG} \
                                --severity HIGH,CRITICAL \
                                --exit-code 0 \
                                --format json \
                                --output trivy-${service}.json
                        """
                    }
                }
            }
        }
        
        stage('Push Images') {
            when {
                expression { params.PUSH_IMAGES == true }
            }
            steps {
                echo '📤 Pushing images to registry...'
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
                            sh """
                                docker push ${params.DOCKER_USERNAME}/helep-${service}:${params.IMAGE_TAG}
                                docker push ${params.DOCKER_USERNAME}/helep-${service}:latest
                            """
                        }
                    }
                }
            }
        }
    }
    
    post {
        success {
            echo '✅ Build pipeline completed successfully!'
        }
        failure {
            echo '❌ Build pipeline failed!'
        }
        always {
            // Archive scan results
            archiveArtifacts artifacts: 'trivy-*.json', allowEmptyArchive: true
            
            // Cleanup
            sh 'docker system prune -f || true'
        }
    }
}
