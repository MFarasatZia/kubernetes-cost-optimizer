# Installation Guide

## Prerequisites

- Kubernetes cluster v1.20+ (tested on 1.24+)
- `kubectl` configured to access your cluster
- `helm` v3.0+ installed
- At least 2 GB of free cluster storage
- Node resources: 2 CPU cores and 4 GB RAM minimum

## Quick Start

### 1. Add Helm Repositories

```bash
# Add Prometheus community charts
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts

# Add Grafana charts
helm repo add grafana https://grafana.github.io/helm-charts

# Update repositories
helm repo update
```

### 2. Create Namespaces

```bash
# Create monitoring namespace
kubectl create namespace monitoring

# Create cost-optimizer namespace
kubectl create namespace cost-optimizer
```

### 3. Deploy Prometheus

```bash
# Deploy Prometheus using custom Helm chart
helm install prometheus ./helm-charts/prometheus \
  --namespace monitoring \
  --values ./helm-charts/prometheus/values.yaml

# Wait for Prometheus to be ready
kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=prometheus-server \
  -n monitoring --timeout=300s
```

### 4. Deploy Grafana

```bash
# Create Grafana secret for admin credentials
kubectl create secret generic grafana-credentials \
  --from-literal=admin-user=admin \
  --from-literal=admin-password=SecurePassword123 \
  -n monitoring

# Deploy Grafana using custom Helm chart
helm install grafana ./helm-charts/grafana \
  --namespace monitoring \
  --values ./helm-charts/grafana/values.yaml

# Wait for Grafana to be ready
kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=grafana \
  -n monitoring --timeout=300s
```

### 5. Deploy Cost Optimizer

```bash
# Build Docker image (if building locally)
docker build -t cost-optimizer:1.0.0 -f Dockerfile .

# Deploy using Helm chart
helm install cost-optimizer ./helm-charts/cost-optimizer \
  --namespace cost-optimizer \
  --values ./helm-charts/cost-optimizer/values.yaml

# Alternatively, apply Kubernetes manifests directly
kubectl apply -f k8s-manifests/cost-optimizer/

# Wait for Cost Optimizer to be ready
kubectl wait --for=condition=ready pod -l app=cost-optimizer \
  -n cost-optimizer --timeout=300s
```

## Verification

### Check Deployment Status

```bash
# Check all deployments
kubectl get deployments -A

# Check pods in monitoring namespace
kubectl get pods -n monitoring

# Check pods in cost-optimizer namespace
kubectl get pods -n cost-optimizer
```

### Access Services

#### Prometheus
```bash
# Port forward to Prometheus
kubectl port-forward -n monitoring svc/prometheus-server 9090:80 &

# Access at http://localhost:9090
```

#### Grafana
```bash
# Port forward to Grafana
kubectl port-forward -n monitoring svc/grafana 3000:80 &

# Access at http://localhost:3000
# Default credentials: admin / SecurePassword123
```

#### Cost Optimizer API
```bash
# Port forward to Cost Optimizer
kubectl port-forward -n cost-optimizer svc/cost-optimizer 8080:80 &

# Access API at http://localhost:8080/api/v1/...
```

## Configuration

### Environment Variables

The Cost Optimizer application supports the following environment variables:

| Variable | Default | Description |
|----------|---------|-------------|
| LOG_LEVEL | INFO | Logging level (DEBUG, INFO, WARNING, ERROR) |
| METRICS_PORT | 8080 | Port for metrics and API server |
| PROMETHEUS_URL | http://prometheus-server | Prometheus server URL |
| ANALYSIS_INTERVAL | 300 | Analysis interval in seconds |
| NAMESPACE | default | Kubernetes namespace to analyze |

### Helm Values Customization

Edit the values files to customize deployment:

- `helm-charts/prometheus/values.yaml` - Prometheus configuration
- `helm-charts/grafana/values.yaml` - Grafana configuration
- `helm-charts/cost-optimizer/values.yaml` - Cost Optimizer configuration

Example custom deployment:

```bash
helm install cost-optimizer ./helm-charts/cost-optimizer \
  --namespace cost-optimizer \
  --set replicaCount=3 \
  --set resources.requests.memory=512Mi \
  --set persistence.size=20Gi
```

## Troubleshooting

### Pods Not Starting

```bash
# Check pod status
kubectl describe pod -n cost-optimizer <pod-name>

# Check logs
kubectl logs -n cost-optimizer -l app=cost-optimizer

# Check events
kubectl get events -n cost-optimizer
```

### Persistent Volume Issues

```bash
# Check PVCs
kubectl get pvc -A

# Check PVs
kubectl get pv

# Describe PVC
kubectl describe pvc -n monitoring
```

### Service Connectivity

```bash
# Test DNS resolution
kubectl run -it --rm debug --image=busybox --restart=Never -- sh

# Inside the container:
nslookup prometheus-server.monitoring.svc.cluster.local
```

## Uninstallation

```bash
# Uninstall Helm releases
helm uninstall prometheus -n monitoring
helm uninstall grafana -n monitoring
helm uninstall cost-optimizer -n cost-optimizer

# Delete manifests (if applied)
kubectl delete -f k8s-manifests/

# Delete namespaces
kubectl delete namespace monitoring
kubectl delete namespace cost-optimizer
```

## Next Steps

1. Configure Grafana dashboards (see GRAFANA_SETUP.md)
2. Set up alerting rules (see MONITORING.md)
3. Configure persistent storage for production use
4. Set up SSL/TLS for ingress endpoints
