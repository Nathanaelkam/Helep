# 🐳 Dockerfiles Implementation Plan

## Overview
This document outlines the Dockerfile structure for all 5 HELEP microservices. All services follow the same pattern since they're all Python FastAPI applications.

---

## 📋 Common Dockerfile Pattern

All services will use:
- **Base Image**: `python:3.12-slim` (lightweight Python image)
- **Working Directory**: `/app`
- **Dependencies**: Install from `requirements.txt`
- **Application Code**: Copy `app/` directory
- **Environment**: Set `PYTHONUNBUFFERED=1` for real-time logs
- **Command**: Run `uvicorn` with the appropriate port

---

## 🔧 Service-Specific Details

| Service | Port | Main Module | Dockerfile Location |
|---------|------|-------------|---------------------|
| user-service | 8001 | `app.main:app` | `services/user-service/Dockerfile` |
| sos-service | 8002 | `app.main:app` | `services/sos-service/Dockerfile` |
| dispatch-service | 8003 | `app.main:app` | `services/dispatch-service/Dockerfile` |
| notification-service | 8004 | `app.main:app` | `services/notification-service/Dockerfile` |
| analytics-service | 8005 | `app.main:app` | `services/analytics-service/Dockerfile` |

---

## 📝 Dockerfile Template

### **services/user-service/Dockerfile**

```dockerfile
# Use Python 3.12 slim image for smaller size
FROM python:3.12-slim

# Set working directory
WORKDIR /app

# Copy requirements first (for better layer caching)
COPY requirements.txt .

# Install Python dependencies
RUN pip install --no-cache-dir -r requirements.txt

# Copy application code
COPY app ./app

# Set environment variable for unbuffered Python output
ENV PYTHONUNBUFFERED=1

# Expose the service port
EXPOSE 8001

# Run the FastAPI application with uvicorn
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8001"]
```

---

### **services/sos-service/Dockerfile**

```dockerfile
# Use Python 3.12 slim image for smaller size
FROM python:3.12-slim

# Set working directory
WORKDIR /app

# Copy requirements first (for better layer caching)
COPY requirements.txt .

# Install Python dependencies
RUN pip install --no-cache-dir -r requirements.txt

# Copy application code
COPY app ./app

# Set environment variable for unbuffered Python output
ENV PYTHONUNBUFFERED=1

# Expose the service port
EXPOSE 8002

# Run the FastAPI application with uvicorn
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8002"]
```

---

### **services/dispatch-service/Dockerfile**

```dockerfile
# Use Python 3.12 slim image for smaller size
FROM python:3.12-slim

# Set working directory
WORKDIR /app

# Copy requirements first (for better layer caching)
COPY requirements.txt .

# Install Python dependencies
RUN pip install --no-cache-dir -r requirements.txt

# Copy application code
COPY app ./app

# Set environment variable for unbuffered Python output
ENV PYTHONUNBUFFERED=1

# Expose the service port
EXPOSE 8003

# Run the FastAPI application with uvicorn
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8003"]
```

---

### **services/notification-service/Dockerfile**

```dockerfile
# Use Python 3.12 slim image for smaller size
FROM python:3.12-slim

# Set working directory
WORKDIR /app

# Copy requirements first (for better layer caching)
COPY requirements.txt .

# Install Python dependencies
RUN pip install --no-cache-dir -r requirements.txt

# Copy application code
COPY app ./app

# Set environment variable for unbuffered Python output
ENV PYTHONUNBUFFERED=1

# Expose the service port
EXPOSE 8004

# Run the FastAPI application with uvicorn
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8004"]
```

---

### **services/analytics-service/Dockerfile**

```dockerfile
# Use Python 3.12 slim image for smaller size
FROM python:3.12-slim

# Set working directory
WORKDIR /app

# Copy requirements first (for better layer caching)
COPY requirements.txt .

# Install Python dependencies
RUN pip install --no-cache-dir -r requirements.txt

# Copy application code
COPY app ./app

# Set environment variable for unbuffered Python output
ENV PYTHONUNBUFFERED=1

# Expose the service port
EXPOSE 8005

# Run the FastAPI application with uvicorn
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8005"]
```

---

## 🎯 Key Dockerfile Features

### 1. **Layer Caching Optimization**
```dockerfile
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY app ./app
```
- Copy `requirements.txt` first, then install dependencies
- This allows Docker to cache the dependency layer
- Only rebuilds dependencies when `requirements.txt` changes

### 2. **Slim Base Image**
```dockerfile
FROM python:3.12-slim
```
- Uses `slim` variant (smaller than full Python image)
- Reduces image size and attack surface
- Still includes necessary system libraries

### 3. **No Cache for pip**
```dockerfile
RUN pip install --no-cache-dir -r requirements.txt
```
- `--no-cache-dir` prevents pip from storing cache
- Reduces final image size

### 4. **Unbuffered Output**
```dockerfile
ENV PYTHONUNBUFFERED=1
```
- Ensures Python output is sent directly to stdout/stderr
- Critical for real-time log viewing in Kubernetes

### 5. **Non-root User (Optional Enhancement)**
For production, you could add:
```dockerfile
RUN useradd -m -u 1000 appuser && chown -R appuser /app
USER appuser
```

---

## 🏗️ Build Commands

### Build Individual Service
```bash
# User Service
docker build -t helep-user-service:latest ./services/user-service

# SOS Service
docker build -t helep-sos-service:latest ./services/sos-service

# Dispatch Service
docker build -t helep-dispatch-service:latest ./services/dispatch-service

# Notification Service
docker build -t helep-notification-service:latest ./services/notification-service

# Analytics Service
docker build -t helep-analytics-service:latest ./services/analytics-service
```

### Build All Services (from root)
```bash
# Build all services at once
docker build -t helep-user-service:latest -f services/user-service/Dockerfile services/user-service
docker build -t helep-sos-service:latest -f services/sos-service/Dockerfile services/sos-service
docker build -t helep-dispatch-service:latest -f services/dispatch-service/Dockerfile services/dispatch-service
docker build -t helep-notification-service:latest -f services/notification-service/Dockerfile services/notification-service
docker build -t helep-analytics-service:latest -f services/analytics-service/Dockerfile services/analytics-service
```

---

## 🧪 Testing Dockerfiles

### Test Build
```bash
cd services/user-service
docker build -t test-user-service .
```

### Test Run (standalone)
```bash
docker run -p 8001:8001 \
  -e KAFKA_BOOTSTRAP=kafka:9092 \
  -e DB_PATH=/data/user.db \
  -e JWT_SECRET=dev-only \
  -e SERVICE_PORT=8001 \
  test-user-service
```

### Test with Docker Compose
```bash
# The existing docker-compose.dev.yml already has inline Dockerfiles
# After creating standalone Dockerfiles, update docker-compose.dev.yml to use them:
docker compose -f docker-compose.dev.yml up --build
```

---

## 📦 Image Size Optimization Tips

### Current Approach (Good)
- ✅ Using `python:3.12-slim` (~130 MB base)
- ✅ Using `--no-cache-dir` for pip
- ✅ Copying only necessary files

### Advanced Optimization (Optional)
```dockerfile
# Multi-stage build (if needed)
FROM python:3.12-slim as builder
WORKDIR /app
COPY requirements.txt .
RUN pip install --user --no-cache-dir -r requirements.txt

FROM python:3.12-slim
WORKDIR /app
COPY --from=builder /root/.local /root/.local
COPY app ./app
ENV PATH=/root/.local/bin:$PATH
ENV PYTHONUNBUFFERED=1
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8001"]
```

---

## 🔐 Security Best Practices

### 1. **Run as Non-root User**
```dockerfile
RUN useradd -m -u 1000 appuser && chown -R appuser /app
USER appuser
```

### 2. **Use Specific Image Tags**
```dockerfile
FROM python:3.12.1-slim  # Instead of python:3.12-slim
```

### 3. **Scan for Vulnerabilities**
```bash
docker scan helep-user-service:latest
```

---

## 📊 Expected Image Sizes

| Service | Estimated Size |
|---------|----------------|
| user-service | ~180-200 MB |
| sos-service | ~180-200 MB |
| dispatch-service | ~180-200 MB |
| notification-service | ~180-200 MB |
| analytics-service | ~180-200 MB |

**Base**: `python:3.12-slim` (~130 MB) + dependencies (~50-70 MB)

---

## ✅ Checklist

- [ ] Create `services/user-service/Dockerfile`
- [ ] Create `services/sos-service/Dockerfile`
- [ ] Create `services/dispatch-service/Dockerfile`
- [ ] Create `services/notification-service/Dockerfile`
- [ ] Create `services/analytics-service/Dockerfile`
- [ ] Test build for each service
- [ ] Test run with docker-compose
- [ ] Verify all services start successfully
- [ ] Check health endpoints (`/healthz`, `/readyz`)

---

## 🚀 Next Steps After Dockerfiles

1. **Update docker-compose.dev.yml** to use standalone Dockerfiles
2. **Push images to container registry** (Docker Hub, GCR, ECR)
3. **Create Kubernetes manifests** (Deployments, Services)
4. **Create Helm charts** for packaging

---

## 📝 Notes

- All Dockerfiles are identical except for the port number in EXPOSE and CMD
- This consistency makes maintenance easier
- Consider creating a template or script to generate them
- For production, add health checks, security scanning, and multi-stage builds
