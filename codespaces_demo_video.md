#!/bin/bash

# HELEP Demo Commands for Video Recording
# Run these commands in order during your 5-minute video

echo "🎬 HELEP Orchestration Demo - GitHub Codespaces"
echo "=============================================="

echo -e "\n=== SECTION 1: Environment ==="
echo "GitHub Codespace Environment:"
pwd
echo ""
echo "Installed Tools:"
docker --version
kubectl version --client 2>/dev/null | head -1
helm version 2>/dev/null | head -1
minikube version 2>/dev/null | head -1

echo -e "\n=== SECTION 2: Kubernetes Cluster ==="
echo "Minikube Status:"
minikube status
echo ""
echo "Kubernetes Nodes:"
kubectl get nodes
echo ""
echo "All Namespaces:"
kubectl get namespaces

echo -e "\n=== SECTION 3: HELEP Deployment ==="
echo "Helm Releases:"
helm list -n helep 2>/dev/null || echo "No helm releases found"
echo ""
echo "HELEP Pods:"
kubectl get pods -n helep 2>/dev/null || echo "No pods found"
echo ""
echo "HELEP Services:"
kubectl get svc -n helep 2>/dev/null || echo "No services found"

echo -e "\n=== SECTION 4: Feature Demonstration ==="
echo "Testing Circuit Breaker (User Service):"
curl -s http://localhost:8001/healthz 2>/dev/null | jq '.circuit_breaker, .status' || echo "Service not accessible"
echo ""
echo "Testing Round-Robin Matcher:"
curl -s -X POST http://localhost:8003/api/dispatch/test-matcher \
  -H "Content-Type: application/json" \
  -d '{"matcher": "roundrobin"}' 2>/dev/null | jq '.' || echo "Dispatch service not accessible"
echo ""
echo "Testing Prometheus Monitoring:"
curl -s http://localhost:9090 2>/dev/null | grep -o "<title>[^<]*</title>" || echo "Prometheus not accessible"

echo -e "\n=== SECTION 5: Configuration Files ==="
echo "Kubernetes Manifests:"
ls k8s/ | head -10
echo ""
echo "Helm Chart Structure:"
tree helm/helep -L 2 2>/dev/null || find helm/helep -type f | head -10
echo ""
echo "Jenkins Pipeline (first 20 lines):"
head -20 Jenkinsfile
echo ""
echo "Docker Compose Configuration:"
head -20 docker-compose.demo.yml

echo -e "\n=============================================="
echo "🎉 Demo Complete!"
echo "Complete orchestration: Docker → Kubernetes → Helm → CI/CD → Monitoring"
echo "All code is production-ready and available in the repository."
