#!/bin/bash

# HELEP Codespaces Setup Script
# Run this in GitHub Codespaces to set up everything

set -e

echo "🚀 Setting up HELEP in GitHub Codespaces"
echo "========================================"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to check command
check_cmd() {
    if command -v $1 &> /dev/null; then
        echo -e "${GREEN}✅ $1 installed${NC}"
    else
        echo -e "${RED}❌ $1 not found${NC}"
        exit 1
    fi
}

# Step 1: Check environment
echo -e "\n${YELLOW}Step 1: Checking environment...${NC}"
check_cmd docker
check_cmd docker-compose
check_cmd kubectl
check_cmd helm
check_cmd minikube

# Step 2: Start Minikube
echo -e "\n${YELLOW}Step 2: Starting Minikube...${NC}"
minikube start --memory=4096 --cpus=2 --driver=docker
minikube status
kubectl get nodes

# Step 3: Build Docker images
echo -e "\n${YELLOW}Step 3: Building Docker images...${NC}"
cd /workspaces/Helep

echo "Building user-service..."
docker build -t helep-user-service services/user-service/

echo "Building sos-service..."
docker build -t helep-sos-service services/sos-service/

echo "Building dispatch-service..."
docker build -t helep-dispatch-service services/dispatch-service/

echo "Building notification-service..."
docker build -t helep-notification-service services/notification-service/

echo "Building analytics-service..."
docker build -t helep-analytics-service services/analytics-service/

# Step 4: Create namespaces
echo -e "\n${YELLOW}Step 4: Creating namespaces...${NC}"
kubectl create namespace helep --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace monitoring --dry-run=client -o yaml | kubectl apply -f -

# Step 5: Deploy with Helm (lightweight)
echo -e "\n${YELLOW}Step 5: Deploying with Helm...${NC}"
helm install helep ./helm/helep -n helep --create-namespace \
  --set user-service.replicaCount=1 \
  --set sos-service.replicaCount=1 \
  --set dispatch-service.replicaCount=1 \
  --set notification-service.replicaCount=1 \
  --set analytics-service.replicaCount=1 \
  --set global.autoscaling.enabled=false \
  --wait

# Step 6: Deploy monitoring
echo -e "\n${YELLOW}Step 6: Deploying monitoring...${NC}"
kubectl apply -f k8s/monitoring/namespace.yaml
kubectl apply -f k8s/monitoring/prometheus-deployment.yaml
kubectl apply -f k8s/monitoring/prometheus-service.yaml

# Step 7: Wait for pods
echo -e "\n${YELLOW}Step 7: Waiting for pods to be ready...${NC}"
echo "Waiting for HELEP pods..."
kubectl wait --for=condition=ready pod -l app.kubernetes.io/instance=helep -n helep --timeout=120s

echo "Waiting for Prometheus..."
kubectl wait --for=condition=ready pod -l app=prometheus -n monitoring --timeout=120s

# Step 8: Set up port forwarding
echo -e "\n${YELLOW}Step 8: Setting up port forwarding...${NC}"
echo "Starting port forwarding in background..."
kubectl port-forward -n helep svc/user-service 8001:8001 > /dev/null 2>&1 &
kubectl port-forward -n helep svc/sos-service 8002:8002 > /dev/null 2>&1 &
kubectl port-forward -n helep svc/dispatch-service 8003:8003 > /dev/null 2>&1 &
kubectl port-forward -n monitoring svc/prometheus 9090:9090 > /dev/null 2>&1 &

sleep 5

# Step 9: Test deployment
echo -e "\n${YELLOW}Step 9: Testing deployment...${NC}"
echo "Testing user-service health..."
curl -s http://localhost:8001/healthz | jq '.status' || echo "User service not ready yet"

echo "Testing sos-service health..."
curl -s http://localhost:8002/healthz | jq '.status' || echo "SOS service not ready yet"

echo "Testing Prometheus..."
curl -s http://localhost:9090 > /dev/null && echo "Prometheus is accessible" || echo "Prometheus not ready yet"

# Step 10: Show status
echo -e "\n${YELLOW}Step 10: Final status...${NC}"
echo "HELEP pods:"
kubectl get pods -n helep

echo -e "\nMonitoring pods:"
kubectl get pods -n monitoring

echo -e "\nServices:"
kubectl get svc -n helep

echo -e "\n${GREEN}=======================================${NC}"
echo -e "${GREEN}🎉 Setup complete!${NC}"
echo -e "${GREEN}=======================================${NC}"
echo ""
echo "Access services:"
echo "• User Service: http://localhost:8001"
echo "• SOS Service: http://localhost:8002"
echo "• Dispatch Service: http://localhost:8003"
echo "• Prometheus: http://localhost:9090"
echo ""
echo "For demo video, run:"
echo "  ./demo.sh"
echo ""
echo "To clean up:"
echo "  helm uninstall helep -n helep"
echo "  kubectl delete namespace helep monitoring"
echo "  minikube stop"
