#!/bin/bash
# Run smoke tests for HELEP deployment

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}🧪 Running HELEP Smoke Tests${NC}"
echo "========================================"

# Configuration
NAMESPACE=${NAMESPACE:-helep}
INGRESS_HOST=${INGRESS_HOST:-helep.local}
TIMEOUT=${TIMEOUT:-30}

# Get ingress IP/hostname
echo -e "${YELLOW}Getting ingress endpoint...${NC}"
INGRESS_IP=$(kubectl get ingress helep-ingress -n "${NAMESPACE}" -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || echo "")
INGRESS_HOSTNAME=$(kubectl get ingress helep-ingress -n "${NAMESPACE}" -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || echo "")

# Use IP if available, otherwise hostname, otherwise localhost
if [ -n "${INGRESS_IP}" ]; then
    BASE_URL="http://${INGRESS_IP}"
    echo -e "${GREEN}Using ingress IP: ${INGRESS_IP}${NC}"
elif [ -n "${INGRESS_HOSTNAME}" ]; then
    BASE_URL="http://${INGRESS_HOSTNAME}"
    echo -e "${GREEN}Using ingress hostname: ${INGRESS_HOSTNAME}${NC}"
else
    # Fallback to port-forward
    echo -e "${YELLOW}No ingress found, using port-forward...${NC}"
    kubectl port-forward -n "${NAMESPACE}" svc/user-service 8001:8001 &
    PF_PID=$!
    sleep 3
    BASE_URL="http://localhost"
fi

# Services to test
declare -A SERVICES=(
    ["user-service"]="8001"
    ["sos-service"]="8002"
    ["dispatch-service"]="8003"
    ["notification-service"]="8004"
    ["analytics-service"]="8005"
)

# Track test results
FAILED_TESTS=()
PASSED_TESTS=()

# Test each service
for SERVICE in "${!SERVICES[@]}"; do
    PORT="${SERVICES[$SERVICE]}"
    
    echo -e "\n${YELLOW}Testing ${SERVICE}...${NC}"
    
    # Test health endpoint
    HEALTH_URL="${BASE_URL}/api/${SERVICE}/healthz"
    
    if [ -n "${INGRESS_IP}" ] || [ -n "${INGRESS_HOSTNAME}" ]; then
        # Using ingress
        HEALTH_URL="${BASE_URL}/api/${SERVICE}/healthz"
    else
        # Using port-forward
        HEALTH_URL="http://localhost:${PORT}/healthz"
    fi
    
    echo -e "  Testing: ${HEALTH_URL}"
    
    if curl -f -s --max-time "${TIMEOUT}" "${HEALTH_URL}" > /dev/null 2>&1; then
        echo -e "${GREEN}  ✅ ${SERVICE} health check passed${NC}"
        PASSED_TESTS+=("${SERVICE}")
    else
        echo -e "${RED}  ❌ ${SERVICE} health check failed${NC}"
        FAILED_TESTS+=("${SERVICE}")
    fi
done

# Test metrics endpoint (user-service as example)
echo -e "\n${YELLOW}Testing metrics endpoint...${NC}"
METRICS_URL="${BASE_URL}/api/user-service/metrics"
if [ -z "${INGRESS_IP}" ] && [ -z "${INGRESS_HOSTNAME}" ]; then
    METRICS_URL="http://localhost:8001/metrics"
fi

if curl -f -s --max-time "${TIMEOUT}" "${METRICS_URL}" | grep -q "# HELP"; then
    echo -e "${GREEN}  ✅ Metrics endpoint working${NC}"
else
    echo -e "${YELLOW}  ⚠️  Metrics endpoint not accessible${NC}"
fi

# Test Kafka connectivity (check if pods are running)
echo -e "\n${YELLOW}Checking Kafka connectivity...${NC}"
KAFKA_PODS=$(kubectl get pods -n kafka -l app.kubernetes.io/name=kafka -o jsonpath='{.items[*].metadata.name}' 2>/dev/null || echo "")
if [ -n "${KAFKA_PODS}" ]; then
    echo -e "${GREEN}  ✅ Kafka pods are running${NC}"
else
    echo -e "${YELLOW}  ⚠️  Kafka pods not found${NC}"
fi

# Cleanup port-forward if used
if [ -n "${PF_PID}" ]; then
    kill "${PF_PID}" 2>/dev/null || true
fi

# Print summary
echo -e "\n${GREEN}======================================${NC}"
echo -e "${GREEN}Smoke Test Summary${NC}"
echo -e "${GREEN}======================================${NC}"
echo -e "${GREEN}Passed: ${#PASSED_TESTS[@]}/${#SERVICES[@]}${NC}"
echo -e "${RED}Failed: ${#FAILED_TESTS[@]}/${#SERVICES[@]}${NC}"

if [ ${#FAILED_TESTS[@]} -gt 0 ]; then
    echo -e "\n${RED}Failed tests:${NC}"
    for TEST in "${FAILED_TESTS[@]}"; do
        echo -e "${RED}  - ${TEST}${NC}"
    done
    exit 1
fi

echo -e "\n${GREEN}✅ All smoke tests passed!${NC}"
