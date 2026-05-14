# 🚀 Dockerfile Quick Reference

## TL;DR - All Dockerfiles Are Nearly Identical!

The only differences between the 5 Dockerfiles are:
1. **EXPOSE port number** (8001, 8002, 8003, 8004, 8005)
2. **CMD port number** (same as EXPOSE)

---

## 📋 Quick Copy-Paste Template

```dockerfile
FROM python:3.12-slim
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY app ./app
ENV PYTHONUNBUFFERED=1
EXPOSE <PORT>
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "<PORT>"]
```

**Replace `<PORT>` with:**
- `8001` for user-service
- `8002` for sos-service
- `8003` for dispatch-service
- `8004` for notification-service
- `8005` for analytics-service

---

## 🎯 Implementation Order

1. **user-service** (Port 8001)
2. **sos-service** (Port 8002)
3. **dispatch-service** (Port 8003)
4. **notification-service** (Port 8004)
5. **analytics-service** (Port 8005)

---

## ⚡ Quick Build & Test

```bash
# Build all services
cd Helep
docker build -t helep-user-service:latest services/user-service
docker build -t helep-sos-service:latest services/sos-service
docker build -t helep-dispatch-service:latest services/dispatch-service
docker build -t helep-notification-service:latest services/notification-service
docker build -t helep-analytics-service:latest services/analytics-service

# Test with docker-compose
docker compose -f docker-compose.dev.yml up --build
```

---

## 📁 File Locations

```
services/
├── user-service/Dockerfile         ← Create this
├── sos-service/Dockerfile          ← Create this
├── dispatch-service/Dockerfile     ← Create this
├── notification-service/Dockerfile ← Create this
└── analytics-service/Dockerfile    ← Create this
```

---

## ✅ Validation Checklist

After creating all Dockerfiles:

- [ ] All 5 Dockerfiles created
- [ ] Each has correct port number (8001-8005)
- [ ] Build succeeds for all services
- [ ] docker-compose.dev.yml works
- [ ] Health endpoints respond (`/healthz`, `/readyz`)

---

## 🔍 Differences from docker-compose.dev.yml

The `docker-compose.dev.yml` uses **inline Dockerfiles** (dockerfile_inline).
We're creating **standalone Dockerfile files** for:
- Better organization
- Easier CI/CD integration
- Standard Docker practices
- Kubernetes compatibility

---

## 💡 Pro Tips

1. **Copy requirements.txt first** - Better layer caching
2. **Use --no-cache-dir** - Smaller images
3. **Set PYTHONUNBUFFERED=1** - Real-time logs
4. **Use python:3.12-slim** - Smaller than full Python image

---

Ready to implement? Say "yes" and I'll create all 5 Dockerfiles! 🚀
