# HELEP Helm Chart

Official Helm chart for deploying the HELEP Emergency Management Platform on Kubernetes.

## Overview

HELEP is a microservices-based emergency management platform built with:
- **5 Microservices**: user, sos, dispatch, notification, analytics
- **Event-Driven Architecture**: Apache Kafka for inter-service communication
- **Auto-Scaling**: Horizontal Pod Autoscaler for all services
- **High Availability**: Multiple replicas with health checks

## Prerequisites

- Kubernetes 1.19+
- Helm 3.0+
- Strimzi Kafka Operator (for Kafka cluster)
- NGINX Ingress Controller
- PersistentVolume provisioner support

## Installation

### Quick Start

```bash
# Install with default values
helm install helep ./helm/helep

# Install in specific namespace
helm install helep ./helm/helep --namespace helep-prod --create-namespace
```

### Development Environment

```bash
helm install helep ./helm/helep -f ./helm/helep/values-dev.yaml
```

### Production Environment

```bash
helm install helep ./helm/helep -f ./helm/helep/values-prod.yaml
```

### Custom Configuration

```bash
helm install helep ./helm/helep \
  --set global.jwtSecret=my-production-secret \
  --set user-service.replicaCount=5 \
  --set ingress.host=helep.example.com
```

## Configuration

### Global Values

| Parameter | Description | Default |
|-----------|-------------|---------|
| `global.namespace` | Kubernetes namespace | `helep` |
| `global.imagePullPolicy` | Image pull policy | `IfNotPresent` |
| `global.kafka.bootstrap` | Kafka bootstrap servers | `helep-kafka-kafka-bootstrap.kafka.svc.cluster.local:9092` |
| `global.jwtSecret` | JWT secret for authentication | `helep-production-secret-change-me-in-production` |
| `global.resources.requests.memory` | Memory request | `128Mi` |
| `global.resources.requests.cpu` | CPU request | `100m` |
| `global.resources.limits.memory` | Memory limit | `512Mi` |
| `global.resources.limits.cpu` | CPU limit | `500m` |
| `global.storage.size` | PVC size | `1Gi` |
| `global.storage.storageClassName` | Storage class | `standard` |
| `global.autoscaling.enabled` | Enable HPA | `true` |
| `global.autoscaling.minReplicas` | Minimum replicas | `2` |
| `global.autoscaling.maxReplicas` | Maximum replicas | `10` |
| `global.autoscaling.targetCPUUtilizationPercentage` | Target CPU % | `70` |
| `global.autoscaling.targetMemoryUtilizationPercentage` | Target Memory % | `80` |

### Service-Specific Values

Each service can be configured individually:

```yaml
user-service:
  enabled: true
  replicaCount: 2
  image:
    repository: helep-user-service
    tag: latest
  service:
    port: 8001
    type: ClusterIP
```

### Ingress Configuration

| Parameter | Description | Default |
|-----------|-------------|---------|
| `ingress.enabled` | Enable ingress | `true` |
| `ingress.className` | Ingress class | `nginx` |
| `ingress.host` | Ingress hostname | `helep.local` |
| `ingress.tls` | TLS configuration | `[]` |

## Upgrading

```bash
# Upgrade with new values
helm upgrade helep ./helm/helep

# Upgrade specific service image
helm upgrade helep ./helm/helep --set user-service.image.tag=v2.0.0

# Upgrade with new values file
helm upgrade helep ./helm/helep -f ./helm/helep/values-prod.yaml
```

## Uninstalling

```bash
# Uninstall release
helm uninstall helep

# Uninstall from specific namespace
helm uninstall helep --namespace helep-prod
```

## Testing

### Dry Run

```bash
# Test installation without deploying
helm install helep ./helm/helep --dry-run --debug

# Generate manifests
helm template helep ./helm/helep > manifests.yaml
```

### Verify Deployment

```bash
# Check all resources
kubectl get all -n helep

# Check pods
kubectl get pods -n helep

# Check services
kubectl get svc -n helep

# Test health endpoint
curl http://helep.local/api/users/healthz
```

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                         Ingress                              │
│                    (helep.local)                             │
└────────────┬────────────────────────────────────────────────┘
             │
    ┌────────┴────────┐
    │                 │
    ▼                 ▼
┌─────────┐      ┌─────────┐      ┌──────────────┐
│  user   │      │   sos   │      │   dispatch   │
│ service │      │ service │      │   service    │
│ (8001)  │      │ (8002)  │      │   (8003)     │
└────┬────┘      └────┬────┘      └──────┬───────┘
     │                │                   │
     └────────────────┼───────────────────┘
                      │
                      ▼
              ┌───────────────┐
              │  Kafka Cluster │
              │  (3 brokers)   │
              └───────┬────────┘
                      │
     ┌────────────────┼───────────────────┐
     │                │                   │
     ▼                ▼                   ▼
┌──────────────┐  ┌──────────┐    ┌──────────┐
│notification  │  │analytics │    │   ...    │
│   service    │  │ service  │    │          │
│   (8004)     │  │ (8005)   │    │          │
└──────────────┘  └──────────┘    └──────────┘
```

## Services

| Service | Port | Description |
|---------|------|-------------|
| user-service | 8001 | Authentication and user management |
| sos-service | 8002 | Emergency trigger and management |
| dispatch-service | 8003 | Responder matching and assignment |
| notification-service | 8004 | SMS and push notifications |
| analytics-service | 8005 | Statistics and reporting |

## Environment-Specific Configurations

### Development (`values-dev.yaml`)
- Single replica per service
- Lower resource limits
- Autoscaling disabled
- Round-robin matcher for testing

### Production (`values-prod.yaml`)
- 3+ replicas per service
- Higher resource limits
- Autoscaling enabled (3-20 replicas)
- TLS enabled
- Nearest matcher for optimal response

## Troubleshooting

### Pods not starting

```bash
# Check pod status
kubectl get pods -n helep

# Describe pod
kubectl describe pod <pod-name> -n helep

# Check logs
kubectl logs <pod-name> -n helep
```

### Services not reachable

```bash
# Check service endpoints
kubectl get endpoints -n helep

# Port-forward for testing
kubectl port-forward svc/user-service 8001:8001 -n helep
```

### Kafka connection issues

```bash
# Check Kafka status
kubectl get kafka -n kafka

# Check Kafka pods
kubectl get pods -n kafka
```

## Contributing

1. Fork the repository
2. Create your feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## License

This project is part of the HELEP capstone project.

## Support

For issues and questions:
- GitHub Issues: https://github.com/MATRIX30/Helep/issues
- Documentation: ./docs/

## Version History

- **1.0.0** - Initial release
  - 5 microservices
  - Kafka integration
  - Auto-scaling support
  - Multi-environment configuration
