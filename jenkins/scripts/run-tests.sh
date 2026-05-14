#!/bin/bash
# Run tests for all HELEP services

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}🧪 Running HELEP Tests${NC}"
echo "========================================"

# Services to test
SERVICES=(
    "user-service"
    "sos-service"
    "dispatch-service"
    "notification-service"
    "analytics-service"
)

# Track test results
FAILED_SERVICES=()
PASSED_SERVICES=()

# Run tests for each service
for SERVICE in "${SERVICES[@]}"; do
    echo -e "\n${YELLOW}Testing ${SERVICE}...${NC}"
    
    cd "services/${SERVICE}"
    
    # Install dependencies
    echo "Installing dependencies..."
    pip install -q -r requirements.txt
    pip install -q pytest pytest-cov pytest-asyncio httpx
    
    # Check if tests directory exists
    if [ -d "tests" ]; then
        # Run tests with coverage
        if pytest tests/ \
            --cov=app \
            --cov-report=term-missing \
            --cov-report=xml \
            --cov-report=html \
            --junitxml=test-results/junit.xml \
            -v; then
            echo -e "${GREEN}✅ ${SERVICE} tests passed${NC}"
            PASSED_SERVICES+=("${SERVICE}")
        else
            echo -e "${RED}❌ ${SERVICE} tests failed${NC}"
            FAILED_SERVICES+=("${SERVICE}")
        fi
    else
        echo -e "${YELLOW}⚠️  No tests found for ${SERVICE}${NC}"
        PASSED_SERVICES+=("${SERVICE}")
    fi
    
    cd ../..
done

# Print summary
echo -e "\n${GREEN}======================================${NC}"
echo -e "${GREEN}Test Summary${NC}"
echo -e "${GREEN}======================================${NC}"
echo -e "${GREEN}Passed: ${#PASSED_SERVICES[@]}${NC}"
echo -e "${RED}Failed: ${#FAILED_SERVICES[@]}${NC}"

if [ ${#FAILED_SERVICES[@]} -gt 0 ]; then
    echo -e "\n${RED}Failed services:${NC}"
    for SERVICE in "${FAILED_SERVICES[@]}"; do
        echo -e "${RED}  - ${SERVICE}${NC}"
    done
    exit 1
fi

echo -e "\n${GREEN}✅ All tests passed!${NC}"
