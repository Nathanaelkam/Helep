# 🔄 CI/CD Pipeline Plan - Jenkins

## Overview

This document outlines the CI/CD pipeline for HELEP using **Jenkins**. The pipeline automates:
- **Building** Docker images
- **Testing** code quality and functionality
- **Pushing** images to container registry
- **Deploying** to Kubernetes clusters

---

## 📁 Directory Structure

```
jenkins/
├── Jenkinsfile                     ← Main pipeline (declarative)
├── Jenkinsfile.scripted            ← Scripted pipeline (alternative)
├── pipelines/
│   ├── ci-pipeline.groovy          ← CI pipeline
│   ├── build-pipeline.groovy       ← Build Docker images
│   ├── deploy-dev.groovy           ← Deploy to Development
│   ├── deploy-staging.groovy       ← Deploy to Staging
│   └── deploy-prod.groovy          ← Deploy to Production
├── scripts/
│   ├── build-images.sh             ← Build all Docker images
│   ├── run-tests.sh                ← Run tests
│   ├── deploy-helm.sh              ← Deploy with Helm
│   └── smoke-tests.sh              ← Smoke tests
└── kubernetes/
    └── jenkins-deployment.yaml     ← Jenkins on Kubernetes
```

---

## 🎯 Pipeline Stages

### **Stage 1: Continuous Integration (CI)**

Triggered on: Push to any branch, Pull Request

**Steps:**
1. **Checkout code**
2. **Set up Python 3.12**
3. **Install dependencies**
4. **Lint code** (flake8, black)
5. **Run unit tests** (pytest)
6. **Code coverage** (pytest-cov)
7. **Security scan** (bandit, safety)

### **Stage 2: Build Docker Images**

Triggered on: Push to main, tags

**Steps:**
1. **Checkout code**
2. **Set up Docker Buildx**
3. **Login to container registry**
4. **Build images** for all 5 services
5. **Tag images** (commit SHA, branch, latest)
6. **Push images** to registry
7. **Scan images** for vulnerabilities (Trivy)

### **Stage 3: Deploy to Development**

Triggered on: Push to main branch

**Steps:**
1. **Checkout code**
2. **Set up kubectl**
3. **Configure kubeconfig**
4. **Deploy with Helm** (values-dev.yaml)
5. **Wait for rollout**
6. **Run smoke tests**
7. **Notify team** (Slack/Email)

### **Stage 4: Deploy to Staging**

Triggered on: Push to staging branch

**Steps:**
1. **Checkout code**
2. **Set up kubectl**
3. **Configure kubeconfig**
4. **Deploy with Helm** (values-staging.yaml)
5. **Wait for rollout**
6. **Run integration tests**
7. **Notify team**

### **Stage 5: Deploy to Production**

Triggered on: Git tag (v*.*.*)

**Steps:**
1. **Checkout code**
2. **Set up kubectl**
3. **Configure kubeconfig**
4. **Deploy with Helm** (values-prod.yaml)
5. **Wait for rollout**
6. **Run smoke tests**
7. **Create GitHub release**
8. **Notify team**

---

## 🐳 Container Registry Options

### **Option 1: Docker Hub**
- Free for public repos
- Easy setup
- Good for learning

### **Option 2: GitHub Container Registry (GHCR)**
- Integrated with GitHub
- Free for public repos
- Better CI/CD integration

### **Option 3: Cloud Provider Registry**
- AWS ECR
- Google GCR
- Azure ACR
- Best for production

---

## 🔐 Secrets Configuration

Required GitHub Secrets:

| Secret | Description | Example |
|--------|-------------|---------|
| `DOCKER_USERNAME` | Docker Hub username | `myuser` |
| `DOCKER_PASSWORD` | Docker Hub password/token | `dckr_pat_...` |
| `KUBE_CONFIG_DEV` | Kubeconfig for dev cluster | Base64 encoded |
| `KUBE_CONFIG_STAGING` | Kubeconfig for staging | Base64 encoded |
| `KUBE_CONFIG_PROD` | Kubeconfig for prod cluster | Base64 encoded |
| `SLACK_WEBHOOK` | Slack webhook URL (optional) | `https://hooks.slack.com/...` |

---

## 📊 Workflow Diagram

```
┌─────────────────────────────────────────────────────────────┐
│                    Developer Workflow                        │
└─────────────────────────────────────────────────────────────┘

Developer pushes code
        ↓
    ┌───────┐
    │  CI   │  ← Lint, Test, Security Scan
    └───┬───┘
        │ ✅ Pass
        ↓
┌───────────────┐
│ Build Images  │  ← Build Docker images
└───────┬───────┘
        │
        ↓
┌───────────────┐
│ Push Registry │  ← Push to Docker Hub/GHCR
└───────┬───────┘
        │
        ├─────────────────┬─────────────────┐
        ↓                 ↓                 ↓
┌──────────────┐  ┌──────────────┐  ┌──────────────┐
│Deploy to Dev │  │Deploy Staging│  │Deploy to Prod│
│(auto on main)│  │(auto on tag) │  │(manual/tag)  │
└──────────────┘  └──────────────┘  └──────────────┘
        │                 │                 │
        ↓                 ↓                 ↓
┌──────────────┐  ┌──────────────┐  ┌──────────────┐
│ Smoke Tests  │  │Integration   │  │ Smoke Tests  │
│              │  │Tests         │  │              │
└──────────────┘  └──────────────┘  └──────────────┘
        │                 │                 │
        ↓                 ↓                 ↓
    Notify Team      Notify Team      Notify Team
```

---

## 🧪 Testing Strategy

### **Unit Tests**
- Test individual functions
- Mock external dependencies
- Fast execution (<1 min)

### **Integration Tests**
- Test service interactions
- Use test Kafka instance
- Medium execution (~5 min)

### **Smoke Tests**
- Test critical paths
- Health endpoints
- Basic API calls
- Fast execution (~2 min)

### **End-to-End Tests**
- Full user workflows
- Signup → SOS → Dispatch → Notification
- Slow execution (~10 min)

---

## 📝 Image Tagging Strategy

```
Format: <registry>/<image>:<tag>

Examples:
- myuser/helep-user-service:latest
- myuser/helep-user-service:main
- myuser/helep-user-service:v1.0.0
- myuser/helep-user-service:sha-abc1234
```

**Tags:**
- `latest` - Latest build from main
- `<branch>` - Latest build from branch
- `<tag>` - Git tag (e.g., v1.0.0)
- `sha-<commit>` - Specific commit

---

## 🔄 Deployment Strategies

### **Rolling Update (Default)**
- Zero downtime
- Gradual rollout
- Easy rollback

### **Blue-Green Deployment**
- Two identical environments
- Switch traffic instantly
- Easy rollback

### **Canary Deployment**
- Deploy to subset of pods
- Monitor metrics
- Gradual rollout

---

## 📊 Monitoring CI/CD

### **Metrics to Track**
- Build success rate
- Build duration
- Deployment frequency
- Lead time for changes
- Mean time to recovery (MTTR)
- Change failure rate

### **Notifications**
- Slack/Discord for build status
- Email for deployment notifications
- GitHub status checks

---

## 🔒 Security Best Practices

1. **Scan Docker images** for vulnerabilities
2. **Use secrets** for sensitive data
3. **Limit permissions** (least privilege)
4. **Sign images** (Docker Content Trust)
5. **Scan dependencies** (Dependabot)
6. **Use private registries** for production

---

## ⏱️ Time Estimate

- **CI workflow**: 30 minutes
- **Docker build workflow**: 30 minutes
- **CD workflows**: 45 minutes (3 environments)
- **Testing setup**: 30 minutes
- **Documentation**: 30 minutes
- **Total**: ~2.5 hours

---

## ✅ Benefits

1. **Automation**
   - No manual builds
   - No manual deployments
   - Consistent process

2. **Quality**
   - Automated testing
   - Code quality checks
   - Security scanning

3. **Speed**
   - Fast feedback
   - Quick deployments
   - Rapid iterations

4. **Reliability**
   - Repeatable process
   - Reduced human error
   - Easy rollbacks

---

## 🚀 Ready to Implement?

Once approved, I'll create:
- ✅ CI workflow (lint, test, security)
- ✅ Docker build workflow
- ✅ CD workflows (dev, staging, prod)
- ✅ Helm lint workflow
- ✅ Security scan workflow
- ✅ Test scripts
- ✅ Complete documentation

**Shall I proceed?** 🤔
