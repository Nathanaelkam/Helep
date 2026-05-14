// Continuous Integration Pipeline
// Runs on every push and pull request

pipeline {
    agent any
    
    environment {
        PYTHON_VERSION = '3.12'
    }
    
    stages {
        stage('Checkout') {
            steps {
                echo '📥 Checking out code...'
                checkout scm
            }
        }
        
        stage('Setup Python') {
            steps {
                echo '🐍 Setting up Python environment...'
                sh '''
                    python3 --version
                    pip3 --version
                '''
            }
        }
        
        stage('Install Dependencies') {
            parallel {
                stage('User Service') {
                    steps {
                        dir('services/user-service') {
                            sh 'pip3 install -r requirements.txt'
                        }
                    }
                }
                stage('SOS Service') {
                    steps {
                        dir('services/sos-service') {
                            sh 'pip3 install -r requirements.txt'
                        }
                    }
                }
                stage('Dispatch Service') {
                    steps {
                        dir('services/dispatch-service') {
                            sh 'pip3 install -r requirements.txt'
                        }
                    }
                }
                stage('Notification Service') {
                    steps {
                        dir('services/notification-service') {
                            sh 'pip3 install -r requirements.txt'
                        }
                    }
                }
                stage('Analytics Service') {
                    steps {
                        dir('services/analytics-service') {
                            sh 'pip3 install -r requirements.txt'
                        }
                    }
                }
            }
        }
        
        stage('Code Quality') {
            parallel {
                stage('Lint - Flake8') {
                    steps {
                        echo '🔍 Running Flake8...'
                        sh '''
                            pip3 install flake8
                            cd services/user-service
                            flake8 app/ --max-line-length=120 --statistics || true
                        '''
                    }
                }
                
                stage('Format - Black') {
                    steps {
                        echo '🔍 Checking code formatting...'
                        sh '''
                            pip3 install black
                            cd services/user-service
                            black --check app/ || true
                        '''
                    }
                }
                
                stage('Type Check - MyPy') {
                    steps {
                        echo '🔍 Running type checks...'
                        sh '''
                            pip3 install mypy
                            cd services/user-service
                            mypy app/ --ignore-missing-imports || true
                        '''
                    }
                }
            }
        }
        
        stage('Security Scan') {
            parallel {
                stage('Dependency Check') {
                    steps {
                        echo '🔒 Scanning dependencies...'
                        sh '''
                            pip3 install safety
                            cd services/user-service
                            safety check -r requirements.txt --json > safety-report.json || true
                        '''
                    }
                }
                
                stage('Code Security') {
                    steps {
                        echo '🔒 Scanning code for security issues...'
                        sh '''
                            pip3 install bandit
                            cd services/user-service
                            bandit -r app/ -f json -o bandit-report.json || true
                        '''
                    }
                }
            }
        }
        
        stage('Unit Tests') {
            steps {
                echo '🧪 Running unit tests...'
                script {
                    sh """
                        chmod +x jenkins/scripts/run-tests.sh
                        ./jenkins/scripts/run-tests.sh
                    """
                }
            }
        }
        
        stage('Helm Lint') {
            steps {
                echo '🔍 Linting Helm charts...'
                sh '''
                    helm lint ./helm/helep
                    helm template helep ./helm/helep --debug > /dev/null
                '''
            }
        }
    }
    
    post {
        always {
            // Publish test results
            junit '**/test-results/*.xml' allowEmptyResults: true
            
            // Publish coverage reports
            publishHTML([
                reportDir: 'services/user-service/htmlcov',
                reportFiles: 'index.html',
                reportName: 'User Service Coverage',
                allowMissing: true
            ])
            
            // Archive security reports
            archiveArtifacts artifacts: '**/safety-report.json', allowEmptyArchive: true
            archiveArtifacts artifacts: '**/bandit-report.json', allowEmptyArchive: true
        }
        
        success {
            echo '✅ CI pipeline passed!'
        }
        
        failure {
            echo '❌ CI pipeline failed!'
        }
    }
}
