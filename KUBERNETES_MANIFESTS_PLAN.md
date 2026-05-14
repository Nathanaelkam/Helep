# ☸️ Kubernetes Manifests Plan - Part C

## Overview

This document outlines the complete Kubernetes infrastructure needed for HELEP. We'll create manifests for all 5 microservices plus supporting infrastructure.

---

## 📁 Directory Structure

```
Helep/
└── k8s/
    ├── namespace.yaml                    ← Namespace for all resources
    ├── configmap.yaml                    ← Shared configuration
    ├── secrets.yaml                      ← Sensitive data (JWT_SECRET)
    ├── kafka/
    │   ├── kafka-namespace.yaml          ← Kafka namespace
    │   ├── strimzi-operator.yaml         ← Strimzi operator (optional)
    │   ├── kafka-cluster.yaml            ← Kafka CR
    │   └── kafka-topics.yaml             ← KafkaTopic CRDs
    ├── services/
    │   ├── user-service/
    │   │   ├── deployment.yaml           ← Deployment
    │   │   ├── service.yaml              ← Service (ClusterIP)
    │   │   ├── hpa.yaml                  ← HorizontalPodAutoscaler
    │   │   └── pvc.yaml                  ← PersistentVolumeClaim
    │   ├── sos-service/
    │   │   ├── deployment.yaml
    │   │   ├── service.yaml
    │   │   ├── hpa.yaml
    │   │   └── pvc.yaml
    │   ├── dispatch-service/
    │   │   ├── deployment.yaml
    │   │   ├── service.yaml
    │   │   ├── hpa.yaml
    │   │   └── pvc.yaml
    │   ├── notification-service/
    │   │   ├── deployment.yaml
    │   │   ├── service.yaml
    │   │   ├── hpa.yaml
    │   │   └── pvc.yaml
    │   └── analytics-service/
    │       ├── deployment.yaml
    │       ├── service.yaml
    │       ├── hpa.yaml
    │       └── pvc.yaml
    ├── ingress.yaml                      ← Ingress for external access
    ├── network-policy.yaml               ← NetworkPolicy for security
    └── monitoring/
        ├── prometheus-config.yaml        ← Prometheus ConfigMap
        ├── prometheus-deployment.yaml    ← Prometheus
        ├── prometheus-service.yaml       ← Prometheus Service
        ├── grafana-deployment.yaml       ← Grafana
        └── grafana-service.yaml          ← Grafana Service
```

---

## 🎯 Core Components to Create

### **1. Namespace** (namespace.yaml)
- Isolate HELEP resources
- Name: `helep`

### **2. ConfigMap** (configmap.yaml)
- Shared configuration for all services
- Environment variables:
  - `KAFKA_BOOTSTRAP`: Kafka broker address
  - `SERVICE_PORT`: Service-specific ports
  - `MATCHER`: Dispatch strategy (for dispatch-service)

### **3. Secret** (secrets.yaml)
- Sensitive data (base64 encoded)
- `JWT_SECRET`: For authentication

### **4. Deployments** (per service)
Each service needs:
- Container spec with image
- Environment variables from ConfigMap/Secret
- Resource requests/limits
- Liveness/readiness probes
- Volume mounts for SQLite

### **5. Services** (per service)
- Type: ClusterIP (internal)
- Expose service ports
- Selector: Match deployment labels

### **6. PersistentVolumeClaims** (per service)
- Storage for SQLite databases
- Size: 1Gi per service
- AccessMode: ReadWriteOnce

### **7. HorizontalPodAutoscaler** (per service)
- Auto-scale based on CPU
- Min replicas: 2
- Max replicas: 10
- Target CPU: 70%

### **8. Ingress** (ingress.yaml)
- External access to services
- Path-based routing:
  - `/api/users/*` → user-service
  - `/api/sos/*` → sos-service
  - `/api/dispatch/*` → dispatch-service
  - `/api/notifications/*` → notification-service
  - `/api/analytics/*` → analytics-service

### **9. NetworkPolicy** (network-policy.yaml)
- Default deny all traffic
- Allow specific service-to-service communication
- Allow Kafka access

---

## 📝 Deployment Template

### **Standard Deployment Structure**

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: <service-name>
  namespace: helep
  labels:
    app: <service-name>
    component: microservice
spec:
  replicas: 2
  selector:
    matchLabels:
      app: <service-name>
  template:
    metadata:
      labels:
        app: <service-name>
    spec:
      containers:
      - name: <service-name>
        image: <image-name>:latest
        imagePullPolicy: Always
        ports:
        - containerPort: <port>
          name: http
        env:
        - name: KAFKA_BOOTSTRAP
          valueFrom:
            configMapKeyRef:
              name: helep-config
              key: kafka_bootstrap
        - name: JWT_SECRET
          valueFrom:
            secretKeyRef:
              name: helep-secrets
              key: jwt_secret
        - name: DB_PATH
          value: /data/<service>.db
        - name: SERVICE_PORT
          value: "<port>"
        resources:
          requests:
            memory: "128Mi"
            cpu: "100m"
          limits:
            memory: "512Mi"
            cpu: "500m"
        livenessProbe:
          httpGet:
            path: /healthz
            port: <port>
          initialDelaySeconds: 30
          periodSeconds: 10
        readinessProbe:
          httpGet:
            path: /readyz
            port: <port>
          initialDelaySeconds: 10
          periodSeconds: 5
        volumeMounts:
        - name: data
          mountPath: /data
      volumes:
      - name: data
        persistentVolumeClaim:
          claimName: <service-name>-pvc
```

---

## 📝 Service Template

```yaml
apiVersion: v1
kind: Service
metadata:
  name: <service-name>
  namespace: helep
  labels:
    app: <service-name>
spec:
  type: ClusterIP
  ports:
  - port: <port>
    targetPort: <port>
    protocol: TCP
    name: http
  selector:
    app: <service-name>
```

---

## 📝 PVC Template

```yaml
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: <service-name>-pvc
  namespace: helep
spec:
  accessModes:
  - ReadWriteOnce
  resources:
    requests:
      storage: 1Gi
  storageClassName: standard
```

---

## 📝 HPA Template

```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: <service-name>-hpa
  namespace: helep
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: <service-name>
  minReplicas: 2
  maxReplicas: 10
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 70
```

---

## 🔧 Service-Specific Configuration

| Service | Port | Image | DB Path | Special Env |
|---------|------|-------|---------|-------------|
| user-service | 8001 | helep-user-service:latest | /data/user.db | - |
| sos-service | 8002 | helep-sos-service:latest | /data/sos.db | - |
| dispatch-service | 8003 | helep-dispatch-service:latest | /data/dispatch.db | MATCHER=nearest |
| notification-service | 8004 | helep-notification-service:latest | /data/notification.db | - |
| analytics-service | 8005 | helep-analytics-service:latest | /data/analytics.db | - |

---

## 🌐 Ingress Configuration

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: helep-ingress
  namespace: helep
  annotations:
    nginx.ingress.kubernetes.io/rewrite-target: /$2
spec:
  ingressClassName: nginx
  rules:
  - host: helep.local
    http:
      paths:
      - path: /api/users(/|$)(.*)
        pathType: ImplementationSpecific
        backend:
          service:
            name: user-service
            port:
              number: 8001
      - path: /api/sos(/|$)(.*)
        pathType: ImplementationSpecific
        backend:
          service:
            name: sos-service
            port:
              number: 8002
      - path: /api/dispatch(/|$)(.*)
        pathType: ImplementationSpecific
        backend:
          service:
            name: dispatch-service
            port:
              number: 8003
      - path: /api/notifications(/|$)(.*)
        pathType: ImplementationSpecific
        backend:
          service:
            name: notification-service
            port:
              number: 8004
      - path: /api/analytics(/|$)(.*)
        pathType: ImplementationSpecific
        backend:
          service:
            name: analytics-service
            port:
              number: 8005
```

---

## 🔒 NetworkPolicy Configuration

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: helep-network-policy
  namespace: helep
spec:
  podSelector: {}
  policyTypes:
  - Ingress
  - Egress
  ingress:
  - from:
    - namespaceSelector:
        matchLabels:
          name: helep
  egress:
  - to:
    - namespaceSelector:
        matchLabels:
          name: helep
  - to:
    - namespaceSelector:
        matchLabels:
          name: kafka
    ports:
    - protocol: TCP
      port: 9092
  - to:
    - namespaceSelector: {}
    ports:
    - protocol: TCP
      port: 53
    - protocol: UDP
      port: 53
```

---

## 📊 Kafka with Strimzi

### **Kafka Cluster CR**

```yaml
apiVersion: kafka.strimzi.io/v1beta2
kind: Kafka
metadata:
  name: helep-kafka
  namespace: kafka
spec:
  kafka:
    version: 3.7.0
    replicas: 3
    listeners:
      - name: plain
        port: 9092
        type: internal
        tls: false
    config:
      offsets.topic.replication.factor: 3
      transaction.state.log.replication.factor: 3
      transaction.state.log.min.isr: 2
      default.replication.factor: 3
      min.insync.replicas: 2
      num.partitions: 3
    storage:
      type: persistent-claim
      size: 10Gi
      deleteClaim: false
  zookeeper:
    replicas: 3
    storage:
      type: persistent-claim
      size: 5Gi
      deleteClaim: false
  entityOperator:
    topicOperator: {}
    userOperator: {}
```

### **Kafka Topics**

```yaml
apiVersion: kafka.strimzi.io/v1beta2
kind: KafkaTopic
metadata:
  name: user.registered
  namespace: kafka
  labels:
    strimzi.io/cluster: helep-kafka
spec:
  partitions: 3
  replicas: 3
  config:
    retention.ms: 604800000  # 7 days
    segment.bytes: 1073741824
---
apiVersion: kafka.strimzi.io/v1beta2
kind: KafkaTopic
metadata:
  name: sos.triggered
  namespace: kafka
  labels:
    strimzi.io/cluster: helep-kafka
spec:
  partitions: 3
  replicas: 3
  config:
    retention.ms: 604800000
---
# ... (repeat for all topics)
```

---

## 🎯 Implementation Order

1. **Create namespace** (namespace.yaml)
2. **Create ConfigMap** (configmap.yaml)
3. **Create Secret** (secrets.yaml)
4. **Create PVCs** (all services)
5. **Create Deployments** (all services)
6. **Create Services** (all services)
7. **Create HPAs** (all services)
8. **Create Ingress** (ingress.yaml)
9. **Create NetworkPolicy** (network-policy.yaml)
10. **Set up Kafka** (Strimzi CRs)

---

## 📦 Total Files to Create

| Category | Count | Files |
|----------|-------|-------|
| **Core** | 3 | namespace, configmap, secrets |
| **Per Service** | 20 | 5 services × 4 files (deployment, service, pvc, hpa) |
| **Networking** | 2 | ingress, network-policy |
| **Kafka** | 3+ | namespace, cluster, topics |
| **Monitoring** | 5 | prometheus, grafana configs |
| **Total** | 33+ | |

---

## ⏱️ Time Estimate

- **Core manifests**: 15 minutes
- **Service manifests**: 30 minutes (templates + customization)
- **Kafka setup**: 20 minutes
- **Ingress + NetworkPolicy**: 15 minutes
- **Monitoring**: 20 minutes
- **Total**: ~1.5-2 hours

---

## ✅ Validation Commands

```bash
# Apply namespace
kubectl apply -f k8s/namespace.yaml

# Apply core resources
kubectl apply -f k8s/configmap.yaml
kubectl apply -f k8s/secrets.yaml

# Apply all service resources
kubectl apply -f k8s/services/

# Apply networking
kubectl apply -f k8s/ingress.yaml
kubectl apply -f k8s/network-policy.yaml

# Check deployments
kubectl get deployments -n helep

# Check pods
kubectl get pods -n helep

# Check services
kubectl get svc -n helep

# Check ingress
kubectl get ingress -n helep

# Check HPA
kubectl get hpa -n helep
```

---

## 🚀 Ready to Implement?

Once you approve this plan, I'll create all the Kubernetes manifests in the proper directory structure!

**Shall I proceed with implementation?** 🤔
