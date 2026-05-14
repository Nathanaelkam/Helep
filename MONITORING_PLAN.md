# 📊 Monitoring Plan - Prometheus + Grafana

## Overview

This document outlines the monitoring infrastructure for HELEP using:
- **Prometheus**: Metrics collection and storage
- **Grafana**: Visualization and dashboards
- **ServiceMonitor**: Automatic service discovery (Prometheus Operator)

---

## 📁 Directory Structure

```
k8s/monitoring/
├── namespace.yaml                    ← Monitoring namespace
├── prometheus/
│   ├── prometheus-config.yaml        ← Prometheus ConfigMap
│   ├── prometheus-deployment.yaml    ← Prometheus Deployment
│   ├── prometheus-service.yaml       ← Prometheus Service
│   ├── prometheus-rbac.yaml          ← RBAC for service discovery
│   └── service-monitor.yaml          ← ServiceMonitor CRDs
├── grafana/
│   ├── grafana-config.yaml           ← Grafana ConfigMap
│   ├── grafana-deployment.yaml       ← Grafana Deployment
│   ├── grafana-service.yaml          ← Grafana Service
│   └── grafana-dashboards.yaml       ← Pre-configured dashboards
└── alerting/
    ├── alertmanager-config.yaml      ← AlertManager ConfigMap
    ├── alertmanager-deployment.yaml  ← AlertManager Deployment
    ├── alertmanager-service.yaml     ← AlertManager Service
    └── alert-rules.yaml              ← Prometheus alert rules
```

---

## 🎯 Metrics Exposed by Services

All HELEP services expose Prometheus metrics at `/metrics` endpoint:

### **Standard Metrics**
- `http_requests_total` - Total HTTP requests
- `http_request_duration_seconds` - Request duration
- `http_requests_in_progress` - Current requests

### **Custom Metrics**

| Service | Metric | Description |
|---------|--------|-------------|
| **user-service** | `helep_user_signups_total` | Total signups |
| | `helep_user_logins_total` | Total logins |
| **sos-service** | `helep_sos_triggers_total` | SOS triggers by mode |
| | `helep_sos_cancels_total` | SOS cancellations |
| **dispatch-service** | `helep_dispatch_assigned_total` | Responder assignments |
| | `helep_dispatch_released_total` | Assignment releases |
| | `helep_dispatch_zone_hits_total` | Danger zone hits |
| **notification-service** | `helep_notifications_sent_total` | Notifications by channel/template |
| **analytics-service** | `helep_analytics_events_total` | Events by stream |

---

## 📊 Grafana Dashboards

### **Dashboard 1: HELEP Overview**
- Total SOS triggers
- Active incidents
- Response times
- Service health status
- Request rates per service

### **Dashboard 2: Service Performance**
- CPU usage per service
- Memory usage per service
- Request latency (p50, p95, p99)
- Error rates
- Pod count

### **Dashboard 3: Business Metrics**
- Signups over time
- SOS triggers by mode (online/offline)
- Responder assignments
- Notification delivery rates
- Zone hit heatmap

### **Dashboard 4: Kafka Metrics**
- Topic lag
- Message throughput
- Consumer group lag
- Broker health

---

## 🔔 Alert Rules

### **Critical Alerts**

1. **Service Down**
   - Trigger: No metrics for 5 minutes
   - Action: Page on-call engineer

2. **High Error Rate**
   - Trigger: Error rate > 5% for 5 minutes
   - Action: Send alert to Slack

3. **High Response Time**
   - Trigger: p95 latency > 1s for 10 minutes
   - Action: Send alert to Slack

4. **Pod Crash Loop**
   - Trigger: Pod restarting > 3 times in 10 minutes
   - Action: Page on-call engineer

### **Warning Alerts**

1. **High CPU Usage**
   - Trigger: CPU > 80% for 15 minutes
   - Action: Send alert to Slack

2. **High Memory Usage**
   - Trigger: Memory > 85% for 15 minutes
   - Action: Send alert to Slack

3. **Kafka Consumer Lag**
   - Trigger: Lag > 1000 messages for 10 minutes
   - Action: Send alert to Slack

---

## 🚀 Deployment Options

### **Option 1: Manual Deployment (K8s Manifests)**
- Deploy Prometheus + Grafana using raw manifests
- Manual configuration
- Full control

### **Option 2: Prometheus Operator**
- Use Prometheus Operator for automated management
- ServiceMonitor for automatic discovery
- Easier to manage

### **Option 3: Helm Charts (kube-prometheus-stack)**
- Use community Helm chart
- Pre-configured dashboards
- Quickest setup

---

## 📝 Prometheus Configuration

```yaml
global:
  scrape_interval: 15s
  evaluation_interval: 15s

scrape_configs:
  # HELEP Services
  - job_name: 'helep-services'
    kubernetes_sd_configs:
      - role: pod
        namespaces:
          names:
            - helep
    relabel_configs:
      - source_labels: [__meta_kubernetes_pod_label_app]
        action: keep
        regex: (user-service|sos-service|dispatch-service|notification-service|analytics-service)
      - source_labels: [__meta_kubernetes_pod_name]
        target_label: pod
      - source_labels: [__meta_kubernetes_pod_label_app]
        target_label: service
      - source_labels: [__address__]
        target_label: __address__
        regex: ([^:]+)(?::\d+)?
        replacement: $1:8001  # Will be overridden per service

  # Kubernetes Metrics
  - job_name: 'kubernetes-nodes'
    kubernetes_sd_configs:
      - role: node
    
  - job_name: 'kubernetes-pods'
    kubernetes_sd_configs:
      - role: pod
```

---

## 📊 Grafana Data Sources

```yaml
apiVersion: 1
datasources:
  - name: Prometheus
    type: prometheus
    access: proxy
    url: http://prometheus-service:9090
    isDefault: true
    editable: true
```

---

## 🎨 Dashboard JSON Structure

```json
{
  "dashboard": {
    "title": "HELEP Overview",
    "panels": [
      {
        "title": "Total SOS Triggers",
        "targets": [
          {
            "expr": "sum(helep_sos_triggers_total)"
          }
        ]
      },
      {
        "title": "Request Rate by Service",
        "targets": [
          {
            "expr": "sum(rate(http_requests_total[5m])) by (service)"
          }
        ]
      }
    ]
  }
}
```

---

## 🔧 Implementation Steps

1. **Create monitoring namespace**
2. **Deploy Prometheus**
   - ConfigMap with scrape configs
   - Deployment with persistent storage
   - Service for access
   - RBAC for Kubernetes API access

3. **Deploy Grafana**
   - ConfigMap with data sources
   - Deployment with persistent storage
   - Service for access
   - Pre-load dashboards

4. **Configure ServiceMonitors** (if using Prometheus Operator)
   - One ServiceMonitor per HELEP service
   - Automatic discovery and scraping

5. **Set up AlertManager**
   - ConfigMap with alert routing
   - Deployment
   - Service

6. **Create Alert Rules**
   - PrometheusRule CRDs
   - Define thresholds and actions

---

## 📦 Resource Requirements

| Component | CPU Request | CPU Limit | Memory Request | Memory Limit | Storage |
|-----------|-------------|-----------|----------------|--------------|---------|
| **Prometheus** | 500m | 2000m | 1Gi | 4Gi | 10Gi |
| **Grafana** | 100m | 500m | 256Mi | 1Gi | 5Gi |
| **AlertManager** | 100m | 500m | 128Mi | 512Mi | 1Gi |

---

## 🌐 Access

### **Prometheus**
- Internal: `http://prometheus-service.monitoring.svc.cluster.local:9090`
- External: Port-forward or Ingress

### **Grafana**
- Internal: `http://grafana-service.monitoring.svc.cluster.local:3000`
- External: Port-forward or Ingress
- Default credentials: `admin / admin` (change on first login)

### **AlertManager**
- Internal: `http://alertmanager-service.monitoring.svc.cluster.local:9093`
- External: Port-forward or Ingress

---

## ⏱️ Time Estimate

- **Prometheus setup**: 30 minutes
- **Grafana setup**: 30 minutes
- **Dashboard creation**: 45 minutes
- **AlertManager setup**: 30 minutes
- **Alert rules**: 30 minutes
- **Testing**: 30 minutes
- **Total**: ~3 hours

---

## ✅ Benefits

1. **Real-time Monitoring**
   - Live metrics from all services
   - Instant visibility into system health

2. **Historical Data**
   - Trend analysis
   - Capacity planning
   - Performance optimization

3. **Alerting**
   - Proactive issue detection
   - Automated notifications
   - Reduced downtime

4. **Business Insights**
   - User behavior tracking
   - Feature usage analytics
   - SLA monitoring

---

## 🚀 Ready to Implement?

Once approved, I'll create:
- ✅ Prometheus manifests with scrape configs
- ✅ Grafana manifests with data sources
- ✅ Pre-configured dashboards (JSON)
- ✅ AlertManager configuration
- ✅ Alert rules for critical metrics
- ✅ ServiceMonitor CRDs
- ✅ Complete documentation

**Shall I proceed?** 🤔
