#!/bin/bash
# Build all Docker images for HELEP services

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}🐳 Building HELEP Docker Images${NC}"
echo "========================================"

# Get image tag from argument or use 'latest'
IMAGE_TAG=${1:-latest}
DOCKER_USERNAME=${DOCKER_USERNAME:-helep}

# Services to build
SERVICES=(
    "user-service"
    "sos-service"
    "dispatch-service"
    "notification-service"
    "analytics-service"
)

# Build each service
for SERVICE in "${SERVICES[@]}"; do
    echo -e "\n${YELLOW}Building ${SERVICE}...${NC}"
    
    IMAGE_NAME="${DOCKER_USERNAME}/helep-${SERVICE}"
    
    docker build \
        -t "${IMAGE_NAME}:${IMAGE_TAG}" \
        -t "${IMAGE_NAME}:latest" \
        -f "services/${SERVICE}/Dockerfile" \
        "services/${SERVICE}"
    
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ ${SERVICE} built successfully${NC}"
    else
        echo -e "${RED}❌ Failed to build ${SERVICE}${NC}"
        exit 1
    fi
done

echo -e "\n${GREEN}✅ All images built successfully!${NC}"
echo -e "\nBuilt images:"
docker images | grep "helep-"

echo -e "\n${GREEN}🎉 Build complete!${NC}"
