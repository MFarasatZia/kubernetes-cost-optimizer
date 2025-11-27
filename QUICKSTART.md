# Quick Start Guide - Kubernetes Cost Optimizer

> Get the Cost Optimizer up and running in 5 minutes! ⚡

## Prerequisites

- Kubernetes cluster (v1.20+)
- `kubectl` and `helm` installed
- At least 4GB RAM available in cluster
- 2GB disk space

## One-Command Deploy

```bash
# Deploy everything with one command
./scripts/deploy.sh
```

That's it! The script will:
- ✅ Create necessary namespaces
- ✅ Add Helm repositories
- ✅ Deploy Prometheus
- ✅ Deploy Grafana
- ✅ Deploy Cost Optimizer
- ✅ Wait for all services to be ready
- ✅ Print access instructions

## Manual Deploy (If Preferred)

```bash
# 1. Create namespaces
kubectl create namespace monitoring
kubectl create namespace cost-optimizer

# 2. Deploy Prometheus
helm install prometheus ./helm-charts/prometheus \
  --namespace monitoring \
  --values ./helm-charts/prometheus/values.yaml

# 3. Deploy Grafana
helm install grafana ./helm-charts/grafana \
  --namespace monitoring \
  --values ./helm-charts/grafana/values.yaml

# 4. Deploy Cost Optimizer
helm install cost-optimizer ./helm-charts/cost-optimizer \
  --namespace cost-optimizer \
  --values ./helm-charts/cost-optimizer/values.yaml
```

## Access Services

### Prometheus
```bash
kubectl port-forward -n monitoring svc/prometheus-server 9090:80 &
open http://localhost:9090
```

### Grafana Dashboard
```bash
kubectl port-forward -n monitoring svc/grafana 3000:80 &
open http://localhost:3000
# Login: admin / SecurePassword123
```

### Cost Optimizer API
```bash
kubectl port-forward -n cost-optimizer svc/cost-optimizer 8080:80 &
curl http://localhost:8080/api/v1/analyze | jq
```

## Quick API Tests

```bash
# Get cost analysis
curl http://localhost:8080/api/v1/analyze | jq '.analysis.total_potential_monthly_savings'

# Get high-severity recommendations
curl http://localhost:8080/api/v1/recommendations?severity=high | jq

# View potential savings
curl http://localhost:8080/api/v1/savings | jq

# Get full report
curl http://localhost:8080/api/v1/report | jq '.summary'
```

## Common Commands

```bash
# Check deployment status
kubectl get pods -n monitoring
kubectl get pods -n cost-optimizer

# View logs
kubectl logs -n cost-optimizer -l app=cost-optimizer -f

# Describe pod
kubectl describe pod -n cost-optimizer <pod-name>

# Get pod metrics
kubectl top pods -n cost-optimizer
```

## Clean Up

```bash
# Automatic cleanup
./scripts/cleanup.sh

# Manual cleanup
helm uninstall prometheus -n monitoring
helm uninstall grafana -n monitoring
helm uninstall cost-optimizer -n cost-optimizer
kubectl delete namespace monitoring cost-optimizer
```

## Troubleshooting

### Pods not starting?
```bash
kubectl describe pod -n cost-optimizer <pod-name>
kubectl logs -n cost-optimizer <pod-name>
```

### Can't connect to services?
```bash
# Check if pods are running
kubectl get pods -n monitoring
kubectl get pods -n cost-optimizer

# Verify services exist
kubectl get svc -n monitoring
kubectl get svc -n cost-optimizer
```

### Port forwarding not working?
```bash
# Kill existing port-forward processes
pkill port-forward

# Try again
kubectl port-forward -n monitoring svc/grafana 3000:80
```

## Next Steps

1. **Explore Grafana Dashboards** → Add custom dashboards
2. **Configure Alerts** → Set up Slack/Email notifications
3. **Review API Docs** → See [API.md](docs/API.md)
4. **Deep Dive Setup** → See [INSTALLATION.md](docs/INSTALLATION.md)

## Help & Support

- 📖 Full documentation: See `/docs` directory
- 📝 README: [README.md](README.md)
- 🐛 Issues: Report on GitHub
- 💬 Questions: Check [INSTALLATION.md](docs/INSTALLATION.md) troubleshooting section

---

**You're all set! Enjoy analyzing your Kubernetes costs.** 🚀
