#!/bin/bash
# Deploy HELEP using Helm

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}🚀 Deploying HELEP with Helm${NC}"
echo "========================================"

# Configuration
RELEASE_NAME=${RELEASE_NAME:-helep}
NAMESPACE=${NAMESPACE:-helep}
CHART_PATH=${CHART_PATH:-./helm/helep}
ENVIRONMENT=${ENVIRONMENT:-dev}
IMAGE_TAG=${IMAGE_TAG:-latest}

# Determine values file based on environment
case $ENVIRONMENT in
    dev)
        VALUES_FILE="${CHART_PATH}/values-dev.yaml"
        ;;
    staging)
        VALUES_FILE="${CHART_PATH}/values.yaml"
        ;;
    prod)
        VALUES_FILE="${CHART_PATH}/values-prod.yaml"
        ;;
    *)
        echo -e "${RED}❌ Unknown environment: ${ENVIRONMENT}${NC}"
        echo "Valid environments: dev, staging, prod"
        exit 1
        ;;
esac

echo -e "${YELLOW}Environment: ${ENVIRONMENT}${NC}"
echo -e "${YELLOW}Release: ${RELEASE_NAME}${NC}"
echo -e "${YELLOW}Namespace: ${NAMESPACE}${NC}"
echo -e "${YELLOW}Chart: ${CHART_PATH}${NC}"
echo -e "${YELLOW}Values: ${VALUES_FILE}${NC}"
echo -e "${YELLOW}Image Tag: ${IMAGE_TAG}${NC}"

# Lint Helm chart
echo -e "\n${YELLOW}Linting Helm chart...${NC}"
helm lint "${CHART_PATH}"

# Create namespace if it doesn't exist
echo -e "\n${YELLOW}Creating namespace...${NC}"
kubectl create namespace "${NAMESPACE}" --dry-run=client -o yaml | kubectl apply -f -

# Deploy with Helm
echo -e "\n${YELLOW}Deploying with Helm...${NC}"
helm upgrade --install "${RELEASE_NAME}" "${CHART_PATH}" \
    --namespace "${NAMESPACE}" \
    --values "${VALUES_FILE}" \
    --set user-service.image.tag="${IMAGE_TAG}" \
    --set sos-service.image.tag="${IMAGE_TAG}" \
    --set dispatch-service.image.tag="${IMAGE_TAG}" \
    --set notification-service.image.tag="${IMAGE_TAG}" \
    --set analytics-service.image.tag="${IMAGE_TAG}" \
    --wait \
    --timeout 10m

# Wait for rollout
echo -e "\n${YELLOW}Waiting for rollout to complete...${NC}"
SERVICES=(
    "user-service"
    "sos-service"
    "dispatch-service"
    "notification-service"
    "analytics-service"
)

for SERVICE in "${SERVICES[@]}"; do
    echo -e "${YELLOW}Waiting for ${SERVICE}...${NC}"
    kubectl rollout status deployment/"${SERVICE}" -n "${NAMESPACE}" --timeout=5m
done

# Show deployment status
echo -e "\n${GREEN}Deployment Status:${NC}"
kubectl get pods -n "${NAMESPACE}"
kubectl get services -n "${NAMESPACE}"
kubectl get ingress -n "${NAMESPACE}"

echo -e "\n${GREEN}✅ Deployment complete!${NC}"
