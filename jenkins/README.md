# Jenkins CI/CD for HELEP

This directory contains Jenkins pipeline configurations and scripts for the HELEP project.

## 📁 Directory Structure

```
jenkins/
├── Jenkinsfile                     # Main declarative pipeline
├── README.md                       # This file
├── pipelines/                      # Additional pipeline definitions
│   ├── ci-pipeline.groovy          # Continuous Integration
│   ├── build-pipeline.groovy       # Build Docker images
│   ├── deploy-dev.groovy           # Deploy to Development
│   ├── deploy-staging.groovy       # Deploy to Staging
│   └── deploy-prod.groovy          # Deploy to Production
├── scripts/                        # Shell scripts used by pipelines
│   ├── build-images.sh             # Build all Docker images
│   ├── run-tests.sh                # Run tests for all services
│   ├── deploy-helm.sh              # Deploy using Helm
│   └── smoke-tests.sh              # Run smoke tests
└── kubernetes/                     # Kubernetes manifests for Jenkins
    └── jenkins-deployment.yaml     # Deploy Jenkins on Kubernetes
```

## 🚀 Quick Start

### 1. Deploy Jenkins on Kubernetes

```bash
# Deploy Jenkins
kubectl apply -f jenkins/kubernetes/jenkins-deployment.yaml

# Get Jenkins initial admin password
kubectl exec -n jenkins $(kubectl get pods -n jenkins -l app=jenkins -o jsonpath='{.items[0].metadata.name}') -- cat /var/jenkins_home/secrets/initialAdminPassword

# Access Jenkins
kubectl port-forward -n jenkins svc/jenkins 8080:8080
# Open http://localhost:8080
```

### 2. Configure Jenkins

1. **Install Required Plugins:**
   - Docker Pipeline
   - Kubernetes
   - Git
   - Pipeline
   - Slack Notification (optional)

2. **Add Credentials:**
   - Docker Hub credentials (`docker-hub-credentials`)
   - Docker username (`docker-username`)
   - Kubeconfig for dev (`kubeconfig-dev`)
   - Kubeconfig for staging (`kubeconfig-staging`)
   - Kubeconfig for prod (`kubeconfig-prod`)
   - Slack webhook (optional)

3. **Create Pipeline Jobs:**
   - Main Pipeline: Use `Jenkinsfile`
   - CI Pipeline: Use `pipelines/ci-pipeline.groovy`
   - Build Pipeline: Use `pipelines/build-pipeline.groovy`
   - Deploy Dev: Use `pipelines/deploy-dev.groovy`
   - Deploy Staging: Use `pipelines/deploy-staging.groovy`
   - Deploy Prod: Use `pipelines/deploy-prod.groovy`

## 📋 Pipelines

### Main Pipeline (`Jenkinsfile`)

Complete CI/CD pipeline that:
- Runs on push to main branch or tags
- Builds, tests, and deploys automatically
- Includes all stages from CI to production deployment

**Triggers:**
- Push to `main` → Deploy to Development
- Push to `staging` → Deploy to Staging
- Git tag `v*.*.*` → Deploy to Production (with approval)

### CI Pipeline (`pipelines/ci-pipeline.groovy`)

Continuous Integration pipeline that:
- Runs on every push and pull request
- Lints code (flake8, black, mypy)
- Runs security scans (safety, bandit)
- Runs unit tests with coverage
- Lints Helm charts

### Build Pipeline (`pipelines/build-pipeline.groovy`)

Builds Docker images for all services:
- Builds all 5 microservices
- Scans images for vulnerabilities (Trivy)
- Pushes to Docker registry
- Can be triggered independently

### Deploy Pipelines

Three deployment pipelines for different environments:

1. **Development** (`deploy-dev.groovy`)
   - Auto-deploys on main branch
   - Uses `values-dev.yaml`
   - Runs smoke tests

2. **Staging** (`deploy-staging.groovy`)
   - Auto-deploys on staging branch
   - Uses `values.yaml`
   - Runs integration tests

3. **Production** (`deploy-prod.groovy`)
   - Requires manual approval
   - Uses `values-prod.yaml`
   - Creates backup before deployment
   - Runs smoke tests
   - Creates release tag

## 🔐 Required Credentials

Add these credentials in Jenkins:

| Credential ID | Type | Description |
|---------------|------|-------------|
| `docker-hub-credentials` | Username/Password | Docker Hub login |
| `docker-username` | Secret text | Docker Hub username |
| `kubeconfig-dev` | Secret file | Kubeconfig for dev cluster |
| `kubeconfig-staging` | Secret file | Kubeconfig for staging cluster |
| `kubeconfig-prod` | Secret file | Kubeconfig for prod cluster |
| `slack-webhook` | Secret text | Slack webhook URL (optional) |

## 🛠️ Scripts

### build-images.sh

Builds Docker images for all services.

```bash
./jenkins/scripts/build-images.sh [IMAGE_TAG]
```

**Environment Variables:**
- `DOCKER_USERNAME`: Docker Hub username (default: helep)
- `IMAGE_TAG`: Image tag (default: latest)

### run-tests.sh

Runs tests for all services with coverage.

```bash
./jenkins/scripts/run-tests.sh
```

### deploy-helm.sh

Deploys HELEP using Helm.

```bash
./jenkins/scripts/deploy-helm.sh
```

**Environment Variables:**
- `RELEASE_NAME`: Helm release name (default: helep)
- `NAMESPACE`: Kubernetes namespace (default: helep)
- `CHART_PATH`: Path to Helm chart (default: ./helm/helep)
- `ENVIRONMENT`: Environment (dev/staging/prod)
- `IMAGE_TAG`: Image tag to deploy

### smoke-tests.sh

Runs smoke tests against deployed services.

```bash
./jenkins/scripts/smoke-tests.sh
```

**Environment Variables:**
- `NAMESPACE`: Kubernetes namespace (default: helep)
- `INGRESS_HOST`: Ingress hostname (default: helep.local)
- `TIMEOUT`: Request timeout in seconds (default: 30)

## 🔄 Workflow

### Development Workflow

```
Developer pushes to main
        ↓
    CI Pipeline
    (lint, test, security)
        ↓
    Build Pipeline
    (build images)
        ↓
    Deploy to Dev
    (automatic)
        ↓
    Smoke Tests
```

### Staging Workflow

```
Merge to staging branch
        ↓
    Build Pipeline
    (build images)
        ↓
    Deploy to Staging
    (automatic)
        ↓
    Integration Tests
```

### Production Workflow

```
Create git tag (v1.0.0)
        ↓
    Build Pipeline
    (build images)
        ↓
    Manual Approval
        ↓
    Backup Current State
        ↓
    Deploy to Production
        ↓
    Smoke Tests
        ↓
    Create Release Tag
```

## 📊 Monitoring

### Pipeline Metrics

Track these metrics in Jenkins:
- Build success rate
- Build duration
- Deployment frequency
- Lead time for changes
- Mean time to recovery (MTTR)

### Notifications

Configure Slack notifications for:
- Build failures
- Deployment success/failure
- Security scan results
- Test failures

## 🔒 Security

### Image Scanning

All Docker images are scanned with Trivy for:
- HIGH and CRITICAL vulnerabilities
- Known CVEs
- Outdated dependencies

### Dependency Scanning

Python dependencies are scanned with:
- **Safety**: Known security vulnerabilities
- **Bandit**: Code security issues

### Best Practices

1. Use specific image tags (not `latest`) in production
2. Scan images before deployment
3. Limit Jenkins permissions (least privilege)
4. Use secrets for sensitive data
5. Enable audit logging
6. Regular security updates

## 🐛 Troubleshooting

### Jenkins Pod Not Starting

```bash
# Check pod status
kubectl get pods -n jenkins

# Check logs
kubectl logs -n jenkins $(kubectl get pods -n jenkins -l app=jenkins -o jsonpath='{.items[0].metadata.name}')

# Check PVC
kubectl get pvc -n jenkins
```

### Pipeline Fails at Docker Build

```bash
# Check Docker daemon
docker ps

# Check Docker socket mount
kubectl describe pod -n jenkins $(kubectl get pods -n jenkins -l app=jenkins -o jsonpath='{.items[0].metadata.name}')
```

### Deployment Fails

```bash
# Check Helm release
helm list -n helep

# Check pod status
kubectl get pods -n helep

# Check logs
kubectl logs -n helep <pod-name>
```

### Smoke Tests Fail

```bash
# Check ingress
kubectl get ingress -n helep

# Check services
kubectl get svc -n helep

# Test manually
curl http://helep.local/api/users/healthz
```

## 📚 Additional Resources

- [Jenkins Documentation](https://www.jenkins.io/doc/)
- [Jenkins Pipeline Syntax](https://www.jenkins.io/doc/book/pipeline/syntax/)
- [Kubernetes Plugin](https://plugins.jenkins.io/kubernetes/)
- [Docker Pipeline Plugin](https://plugins.jenkins.io/docker-workflow/)

## 🤝 Contributing

When adding new pipelines or scripts:
1. Follow existing naming conventions
2. Add proper error handling
3. Include logging and status messages
4. Update this README
5. Test in development environment first

## 📝 License

This CI/CD configuration is part of the HELEP project.
