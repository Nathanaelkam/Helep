# 📦 Helm Charts Plan - Part D

## Overview

This document outlines the Helm chart structure for HELEP. We'll create an **umbrella chart** that includes sub-charts for each microservice, making deployment and configuration management easier.

---

## 📁 Helm Chart Structure

```
helm/
└── helep/                                    ← Umbrella chart
    ├── Chart.yaml                            ← Chart metadata
    ├── values.yaml                           ← Default values
    ├── values-dev.yaml                       ← Development overrides
    ├── values-prod.yaml                      ← Production overrides
    ├── templates/
    │   ├── namespace.yaml                    ← Namespace
    │   ├── configmap.yaml                    ← Global ConfigMap
    │   ├── secrets.yaml                      ← Global Secrets
    │   ├── ingress.yaml                      ← Ingress
    │   ├── network-policy.yaml               ← NetworkPolicy
    │   └── NOTES.txt                         ← Post-install notes
    └── charts/                               ← Sub-charts
        ├── user-service/
        │   ├── Chart.yaml
        │   ├── values.yaml
        │   └── templates/
        │       ├── deployment.yaml
        │       ├── service.yaml
        │       ├── pvc.yaml
        │       └── hpa.yaml
        ├── sos-service/
        │   ├── Chart.yaml
        │   ├── values.yaml
        │   └── templates/
        │       ├── deployment.yaml
        │       ├── service.yaml
        │       ├── pvc.yaml
        │       └── hpa.yaml
        ├── dispatch-service/
        │   ├── Chart.yaml
        │   ├── values.yaml
        │   └── templates/
        │       ├── deployment.yaml
        │       ├── service.yaml
        │       ├── pvc.yaml
        │       └── hpa.yaml
        ├── notification-service/
        │   ├── Chart.yaml
        │   ├── values.yaml
        │   └── templates/
        │       ├── deployment.yaml
        │       ├── service.yaml
        │       ├── pvc.yaml
        │       └── hpa.yaml
        └── analytics-service/
            ├── Chart.yaml
            ├── values.yaml
            └── templates/
                ├── deployment.yaml
                ├── service.yaml
                ├── pvc.yaml
                └── hpa.yaml
```

---

## 🎯 Key Features

### **1. Umbrella Chart Pattern**
- Single chart that manages all sub-charts
- Centralized configuration
- Easy to deploy entire stack with one command

### **2. Values Hierarchy**
```
Global values (helep/values.yaml)
    ↓
Environment-specific (values-dev.yaml, values-prod.yaml)
    ↓
Service-specific (charts/*/values.yaml)
    ↓
Command-line overrides (--set)
```

### **3. Templating Benefits**
- DRY (Don't Repeat Yourself)
- Easy configuration changes
- Environment-specific deployments
- Version management

---

## 📝 Umbrella Chart (helep/Chart.yaml)

```yaml
apiVersion: v2
name: helep
description: HELEP Emergency Management Platform
type: application
version: 1.0.0
appVersion: "1.0.0"
keywords:
  - emergency
  - microservices
  - kafka
maintainers:
  - name: HELEP Team
    email: team@helep.local
dependencies:
  - name: user-service
    version: 1.0.0
    condition: user-service.enabled
  - name: sos-service
    version: 1.0.0
    condition: sos-service.enabled
  - name: dispatch-service
    version: 1.0.0
    condition: dispatch-service.enabled
  - name: notification-service
    version: 1.0.0
    condition: notification-service.enabled
  - name: analytics-service
    version: 1.0.0
    condition: analytics-service.enabled
```

---

## 📝 Global Values (helep/values.yaml)

```yaml
# Global configuration
global:
  namespace: helep
  imagePullPolicy: IfNotPresent
  
  # Kafka configuration
  kafka:
    bootstrap: "helep-kafka-kafka-bootstrap.kafka.svc.cluster.local:9092"
  
  # JWT secret
  jwtSecret: "helep-production-secret-change-me-in-production"
  
  # Resource defaults
  resources:
    requests:
      memory: "128Mi"
      cpu: "100m"
    limits:
      memory: "512Mi"
      cpu: "500m"
  
  # Storage defaults
  storage:
    size: "1Gi"
    storageClassName: "standard"
  
  # HPA defaults
  autoscaling:
    enabled: true
    minReplicas: 2
    maxReplicas: 10
    targetCPUUtilizationPercentage: 70
    targetMemoryUtilizationPercentage: 80

# Ingress configuration
ingress:
  enabled: true
  className: nginx
  host: helep.local
  annotations:
    nginx.ingress.kubernetes.io/rewrite-target: /$2
    nginx.ingress.kubernetes.io/ssl-redirect: "false"

# NetworkPolicy
networkPolicy:
  enabled: true

# Service-specific configurations
user-service:
  enabled: true
  replicaCount: 2
  image:
    repository: helep-user-service
    tag: latest
  service:
    port: 8001

sos-service:
  enabled: true
  replicaCount: 2
  image:
    repository: helep-sos-service
    tag: latest
  service:
    port: 8002

dispatch-service:
  enabled: true
  replicaCount: 2
  image:
    repository: helep-dispatch-service
    tag: latest
  service:
    port: 8003
  matcher: "nearest"

notification-service:
  enabled: true
  replicaCount: 2
  image:
    repository: helep-notification-service
    tag: latest
  service:
    port: 8004

analytics-service:
  enabled: true
  replicaCount: 2
  image:
    repository: helep-analytics-service
    tag: latest
  service:
    port: 8005
```

---

## 📝 Environment-Specific Values

### **Development (values-dev.yaml)**

```yaml
global:
  imagePullPolicy: Always
  jwtSecret: "dev-only-secret"
  
  resources:
    requests:
      memory: "64Mi"
      cpu: "50m"
    limits:
      memory: "256Mi"
      cpu: "250m"
  
  autoscaling:
    enabled: false

user-service:
  replicaCount: 1

sos-service:
  replicaCount: 1

dispatch-service:
  replicaCount: 1
  matcher: "roundrobin"  # Test round-robin in dev

notification-service:
  replicaCount: 1

analytics-service:
  replicaCount: 1

ingress:
  host: helep-dev.local
```

### **Production (values-prod.yaml)**

```yaml
global:
  imagePullPolicy: IfNotPresent
  
  resources:
    requests:
      memory: "256Mi"
      cpu: "200m"
    limits:
      memory: "1Gi"
      cpu: "1000m"
  
  storage:
    size: "10Gi"
  
  autoscaling:
    enabled: true
    minReplicas: 3
    maxReplicas: 20

user-service:
  replicaCount: 3

sos-service:
  replicaCount: 3

dispatch-service:
  replicaCount: 3

notification-service:
  replicaCount: 3

analytics-service:
  replicaCount: 3

ingress:
  host: helep.example.com
  annotations:
    cert-manager.io/cluster-issuer: "letsencrypt-prod"
  tls:
    - secretName: helep-tls
      hosts:
        - helep.example.com
```

---

## 📝 Sub-Chart Template (Deployment)

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ include "service.fullname" . }}
  namespace: {{ .Values.global.namespace }}
  labels:
    {{- include "service.labels" . | nindent 4 }}
spec:
  replicas: {{ .Values.replicaCount }}
  selector:
    matchLabels:
      {{- include "service.selectorLabels" . | nindent 6 }}
  template:
    metadata:
      labels:
        {{- include "service.selectorLabels" . | nindent 8 }}
    spec:
      containers:
      - name: {{ .Chart.Name }}
        image: "{{ .Values.image.repository }}:{{ .Values.image.tag }}"
        imagePullPolicy: {{ .Values.global.imagePullPolicy }}
        ports:
        - containerPort: {{ .Values.service.port }}
          name: http
        env:
        - name: KAFKA_BOOTSTRAP
          value: {{ .Values.global.kafka.bootstrap }}
        - name: JWT_SECRET
          valueFrom:
            secretKeyRef:
              name: helep-secrets
              key: jwt_secret
        - name: DB_PATH
          value: /data/{{ .Chart.Name }}.db
        - name: SERVICE_PORT
          value: "{{ .Values.service.port }}"
        {{- if .Values.matcher }}
        - name: MATCHER
          value: {{ .Values.matcher }}
        {{- end }}
        resources:
          {{- toYaml .Values.global.resources | nindent 10 }}
        livenessProbe:
          httpGet:
            path: /healthz
            port: {{ .Values.service.port }}
          initialDelaySeconds: 30
          periodSeconds: 10
        readinessProbe:
          httpGet:
            path: /readyz
            port: {{ .Values.service.port }}
          initialDelaySeconds: 10
          periodSeconds: 5
        volumeMounts:
        - name: data
          mountPath: /data
      volumes:
      - name: data
        persistentVolumeClaim:
          claimName: {{ include "service.fullname" . }}-pvc
```

---

## 🚀 Deployment Commands

### **Install**

```bash
# Install with default values
helm install helep ./helm/helep

# Install with development values
helm install helep ./helm/helep -f ./helm/helep/values-dev.yaml

# Install with production values
helm install helep ./helm/helep -f ./helm/helep/values-prod.yaml

# Install with custom namespace
helm install helep ./helm/helep --namespace helep-prod --create-namespace

# Install with overrides
helm install helep ./helm/helep \
  --set global.jwtSecret=my-secret \
  --set user-service.replicaCount=5
```

### **Upgrade**

```bash
# Upgrade release
helm upgrade helep ./helm/helep

# Upgrade with new values
helm upgrade helep ./helm/helep -f ./helm/helep/values-prod.yaml

# Upgrade specific service
helm upgrade helep ./helm/helep --set user-service.image.tag=v2.0.0
```

### **Uninstall**

```bash
# Uninstall release
helm uninstall helep

# Uninstall from specific namespace
helm uninstall helep --namespace helep-prod
```

### **Dry Run**

```bash
# Test without installing
helm install helep ./helm/helep --dry-run --debug

# Generate manifests
helm template helep ./helm/helep > manifests.yaml
```

---

## 🎯 Helm Helper Functions

### **_helpers.tpl**

```yaml
{{/*
Expand the name of the chart.
*/}}
{{- define "service.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "service.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- printf "%s" $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "service.labels" -}}
helm.sh/chart: {{ include "service.chart" . }}
{{ include "service.selectorLabels" . }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "service.selectorLabels" -}}
app.kubernetes.io/name: {{ include "service.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "service.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}
```

---

## ✅ Benefits of Helm Charts

1. **Single Command Deployment**
   - Deploy entire stack with one command
   - No need to apply 34 separate manifests

2. **Configuration Management**
   - Centralized values
   - Environment-specific configurations
   - Easy to override values

3. **Version Control**
   - Track chart versions
   - Rollback to previous versions
   - Upgrade management

4. **Templating**
   - DRY principle
   - Reusable components
   - Conditional resources

5. **Dependency Management**
   - Manage service dependencies
   - Enable/disable services
   - Version pinning

---

## 📊 Total Files to Create

| Category | Count | Files |
|----------|-------|-------|
| **Umbrella Chart** | 7 | Chart.yaml, values.yaml, values-dev.yaml, values-prod.yaml, templates/* |
| **Sub-Charts** | 25 | 5 services × 5 files (Chart.yaml, values.yaml, _helpers.tpl, templates/*) |
| **Total** | 32 | |

---

## ⏱️ Time Estimate

- **Umbrella chart**: 20 minutes
- **Sub-charts**: 40 minutes (templates + values)
- **Testing**: 15 minutes
- **Documentation**: 10 minutes
- **Total**: ~1.5 hours

---

## 🚀 Ready to Implement?

Once you approve, I'll create all Helm charts with:
- ✅ Umbrella chart with dependencies
- ✅ Sub-charts for each service
- ✅ Environment-specific values
- ✅ Helper functions
- ✅ NOTES.txt for post-install instructions
- ✅ Complete documentation

**Shall I proceed?** 🤔
