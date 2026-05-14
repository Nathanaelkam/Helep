#!/bin/bash

# HELEP Demo Script
# Run this script for a live demo or video recording

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}🎬 HELEP Emergency Management Platform Demo${NC}"
echo "=============================================="

# Function to print section headers
section() {
    echo -e "\n${GREEN}=== $1 ===${NC}"
}

# Function to run command with output
run_cmd() {
    echo -e "${YELLOW}Command: $1${NC}"
    eval "$1"
    echo ""
}

# Function to wait for service
wait_for_service() {
    local service=$1
    local port=$2
    local max_attempts=30
    local attempt=1
    
    echo -e "${YELLOW}Waiting for $service on port $port...${NC}"
    
    while [ $attempt -le $max_attempts ]; do
        if curl -s -f "http://localhost:$port/healthz" > /dev/null 2>&1; then
            echo -e "${GREEN}✅ $service is ready!${NC}"
            return 0
        fi
        
        echo -e "${YELLOW}Attempt $attempt/$max_attempts: $service not ready yet...${NC}"
        sleep 2
        attempt=$((attempt + 1))
    done
    
    echo -e "${RED}❌ $service failed to start${NC}"
    return 1
}

# Start the demo
section "1. Project Overview"
echo "HELEP is an emergency management platform with 5 microservices:"
echo "  • User Service (8001) - Authentication and user management"
echo "  • SOS Service (8002) - Emergency alert handling"
echo "  • Dispatch Service (8003) - Responder coordination"
echo "  • Notification Service (8004) - User notifications"
echo "  • Analytics Service (8005) - Data analysis and reporting"

section "2. Starting Services"
run_cmd "docker-compose -f docker-compose.demo.yml up -d"
sleep 5

# Wait for services to be ready
wait_for_service "User Service" 8001
wait_for_service "SOS Service" 8002
wait_for_service "Dispatch Service" 8003
wait_for_service "Notification Service" 8004
wait_for_service "Analytics Service" 8005

section "3. Show Running Containers"
run_cmd "docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'"

section "4. Circuit Breaker Demonstration"
echo "Each service has a Circuit Breaker for fault tolerance:"
echo "  • CLOSED: Normal operation"
echo "  • OPEN: Too many failures, requests rejected"
echo "  • HALF_OPEN: Testing if service recovered"
echo ""
echo "Testing health endpoints (Circuit Breaker should be CLOSED):"
run_cmd "curl -s http://localhost:8001/healthz | jq -r '.status, .circuit_breaker'"
run_cmd "curl -s http://localhost:8002/healthz | jq -r '.status, .circuit_breaker'"

section "5. Matcher Strategies"
echo "Dispatch Service has 3 matcher strategies:"
echo "  1. Nearest - Geographical proximity"
echo "  2. Credibility - User rating based"
echo "  3. Round-Robin - Rotation based (newly implemented)"
echo ""
echo "Testing Round-Robin matcher:"
run_cmd "curl -s -X POST http://localhost:8003/api/dispatch/test-matcher \
  -H 'Content-Type: application/json' \
  -d '{\"matcher\": \"roundrobin\"}' | jq"

section "6. Kafka Event Flow"
echo "Services communicate via Kafka events. Topics:"
run_cmd "docker exec helep-kafka-1 kafka-topics --list --bootstrap-server localhost:9092"

section "7. Complete Workflow Demo"
echo "Demonstrating a complete emergency response:"

# Create a test user
echo -e "\n${YELLOW}Step 1: User Signup${NC}"
run_cmd "curl -s -X POST http://localhost:8001/api/users/signup \
  -H 'Content-Type: application/json' \
  -d '{\"email\": \"demo@helep.com\", \"password\": \"secure123\", \"name\": \"Demo User\", \"latitude\": 40.7128, \"longitude\": -74.0060}' | jq"

# Create a responder
echo -e "\n${YELLOW}Step 2: Create Responder${NC}"
run_cmd "curl -s -X POST http://localhost:8001/api/users/signup \
  -H 'Content-Type: application/json' \
  -d '{\"email\": \"responder@helep.com\", \"password\": \"secure456\", \"name\": \"Emergency Responder\", \"is_responder\": true, \"latitude\": 40.7138, \"longitude\": -74.0050}' | jq"

# Trigger SOS
echo -e "\n${YELLOW}Step 3: Trigger SOS Alert${NC}"
run_cmd "curl -s -X POST http://localhost:8002/api/sos/trigger \
  -H 'Content-Type: application/json' \
  -d '{\"user_id\": 1, \"latitude\": 40.7128, \"longitude\": -74.0060, \"emergency_type\": \"medical\", \"description\": \"Chest pain\"}' | jq"

# Check dispatch
echo -e "\n${YELLOW}Step 4: Check Dispatch Assignments${NC}"
sleep 2
run_cmd "curl -s http://localhost:8003/api/dispatch/assignments | jq"

# Check notifications
echo -e "\n${YELLOW}Step 5: Check Notifications${NC}"
run_cmd "curl -s http://localhost:8004/api/notifications | jq"

# Check analytics
echo -e "\n${YELLOW}Step 6: Check Analytics${NC}"
run_cmd "curl -s http://localhost:8005/api/analytics/stats | jq"

section "8. Metrics and Monitoring"
echo "Each service exposes Prometheus metrics:"
run_cmd "curl -s http://localhost:8001/metrics | grep -E '(HELP|TYPE)' | head -10"

section "9. Project Documentation"
echo "Complete documentation is available:"
echo "  • PROJECT_SUMMARY.md - Complete project overview"
echo "  • DEMO_SCRIPT.md - Demo video script"
echo "  • README.md - Getting started guide"
echo "  • All planning and completion documents"

section "10. Cleanup"
read -p "Press Enter to stop services and clean up..."
run_cmd "docker-compose -f docker-compose.demo.yml down"

echo -e "\n${GREEN}=============================================${NC}"
echo -e "${GREEN}🎉 Demo Complete!${NC}"
echo -e "${GREEN}=============================================${NC}"
echo ""
echo "Key features demonstrated:"
echo "  ✅ 5 Microservices architecture"
echo "  ✅ Circuit Breaker pattern"
echo "  ✅ 3 Matcher strategies (including Round-Robin)"
echo "  ✅ Kafka event-driven communication"
echo "  ✅ Complete emergency workflow"
echo "  ✅ Docker containerization"
echo "  ✅ Production-ready patterns"
echo ""
echo "The project is complete and ready for submission!"
