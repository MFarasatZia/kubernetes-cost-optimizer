# Grafana Setup Guide

## Initial Access

### Port Forwarding
```bash
kubectl port-forward -n monitoring svc/grafana 3000:80
```

Access Grafana at: `http://localhost:3000`

### Default Credentials
- Username: `admin`
- Password: `SecurePassword123` (or your custom password)

## Dashboard Setup

### 1. Add Data Source

1. Go to **Configuration** → **Data Sources**
2. Click **Add data source**
3. Select **Prometheus**
4. Set URL to: `http://prometheus-server:80`
5. Click **Save & test**

### 2. Import Kubernetes Dashboards

#### Option A: Import from Grafana Labs

1. Go to **+ → Import**
2. Enter Dashboard ID: `7249` (Kubernetes Cluster Monitoring)
3. Select Prometheus data source
4. Click **Import**

Available Dashboard IDs:
- **7249** - Kubernetes Cluster Monitoring
- **10631** - Kubernetes Cluster Monitoring (Detailed)
- **1860** - Node Exporter Full
- **3662** - Prometheus 2.0 Overview

#### Option B: Create Custom Cost Optimization Dashboard

1. Go to **+ → Dashboard**
2. Click **Add new panel**
3. Use the following queries:

### Cost Optimization Metrics

#### CPU Over-Allocation
```promql
sum by (pod) (rate(container_cpu_usage_seconds_total[5m])) /
sum by (pod) (container_spec_cpu_shares{container_name!=""}) * 100
```

#### Memory Utilization
```promql
sum by (pod) (container_memory_usage_bytes) /
sum by (pod) (container_spec_memory_limit_bytes) * 100
```

#### Node Utilization
```promql
(1 - (avg by (node) (rate(node_cpu_seconds_total{mode="idle"}[5m])))) * 100
```

#### Pod Count by Node
```promql
count by (node) (container_last_seen)
```

## Dashboard Configuration

### Recommended Panels

1. **Cost Optimizer Status** (Stat Panel)
   - Query: `cost_optimizer_analysis_runs_total`
   - Show: Single stat
   - Unit: short

2. **Potential Monthly Savings** (Stat Panel)
   - Query: `cost_optimizer_potential_savings{metric_type="total"}`
   - Show: Single stat with sparkline
   - Unit: currencyUSD

3. **Recommendations by Type** (Bar Chart)
   - Query: `cost_optimizer_recommendations_total`
   - Group by: `recommendation_type`

4. **Cluster CPU Utilization** (Gauge)
   - Query: `sum(rate(container_cpu_usage_seconds_total[5m])) / sum(machine_cpu_cores) * 100`
   - Threshold: 50, 80
   - Gauge: 0-100%

5. **Cluster Memory Utilization** (Gauge)
   - Query: `sum(container_memory_usage_bytes) / sum(machine_memory_bytes) * 100`
   - Threshold: 50, 80
   - Gauge: 0-100%

6. **Node Status** (Table)
   - Columns: Node, CPU, Memory, Pod Count
   - Show: All nodes with resource usage

## Alert Configuration

### 1. Create Alert Rules

Go to **Alerting** → **Alert rules** → **Create alert rule**

#### High CPU Over-Allocation
```
Alert name: HighCPUOverAllocation
Condition: `cost_optimizer_recommendations_total{recommendation_type="cpu_over_allocation"} > 10`
Evaluation: Every 5m
For: 15m
```

#### High Memory Over-Allocation
```
Alert name: HighMemoryOverAllocation
Condition: `cost_optimizer_recommendations_total{recommendation_type="memory_over_allocation"} > 10`
Evaluation: Every 5m
For: 15m
```

#### Idle Nodes Detected
```
Alert name: IdleNodesDetected
Condition: `cost_optimizer_recommendations_total{recommendation_type="idle_nodes"} > 0`
Evaluation: Every 10m
For: 30m
```

### 2. Configure Notification Channels

Go to **Alerting** → **Notification channels**

#### Email Notifications
1. Click **New channel**
2. Type: Email
3. Set recipient email
4. Include dashboard link in notification

#### Slack Integration
1. Click **New channel**
2. Type: Slack
3. Webhook URL: (from Slack app)
4. Channel: #cost-alerts
5. Mention groups: `@devops`

## User Management

### Create Read-Only User
```bash
1. Go to Configuration → Users
2. Click Invite
3. Fill in user details
4. Role: Viewer
5. Set password
6. Invite user
```

### Create Editor User
```bash
1. Go to Configuration → Users
2. Click Invite
3. Role: Editor
4. Permissions: Can create dashboards, can manage alerts
```

## Dashboard Sharing

### Export Dashboard
1. Open dashboard
2. Click **Share** (top right)
3. Click **Export**
4. Download JSON

### Import Shared Dashboard
1. Go to **+ → Import**
2. Upload JSON file or paste JSON
3. Select data source
4. Click **Import**

## Performance Optimization

### Query Optimization
1. Use appropriate time ranges (not too long)
2. Downsample data for historical views
3. Use `rate()` for counters
4. Avoid expensive joins

### Dashboard Performance
- Limit panels per dashboard to 12
- Use single statistics for KPIs
- Cache frequently accessed dashboards
- Use dashboard folders for organization

## Backup and Restore

### Backup Grafana Data
```bash
# Backup SQLite database
kubectl exec -n monitoring grafana-0 -- \
  tar czf /tmp/grafana-backup.tar.gz /var/lib/grafana/

kubectl cp monitoring/grafana-0:/tmp/grafana-backup.tar.gz ./grafana-backup.tar.gz
```

### Backup as Code
Use the Helm values to track configuration:
```bash
helm get values grafana -n monitoring > grafana-values.yaml
```

## Troubleshooting

### Grafana Won't Start
```bash
kubectl logs -n monitoring -l app.kubernetes.io/name=grafana
kubectl describe pod -n monitoring -l app.kubernetes.io/name=grafana
```

### Data Source Connection Issues
1. Check Prometheus is running: `kubectl get pods -n monitoring`
2. Test connectivity: `kubectl exec -n monitoring grafana-0 -- curl http://prometheus-server:80`
3. Verify service name and port

### Dashboard Import Errors
- Check Prometheus data source is available
- Verify queries use correct metric names
- Check time range is valid

## Advanced Configuration

### LDAP Integration
Edit `helm-charts/grafana/values.yaml`:
```yaml
ldap:
  enabled: true
  config: |
    [[ldap]]
    host = "ldap.example.com"
    port = 389
    ...
```

### OAuth2 Integration
```yaml
env:
  - name: GF_AUTH_GENERIC_OAUTH_ENABLED
    value: "true"
  - name: GF_AUTH_GENERIC_OAUTH_CLIENT_ID
    value: "your-client-id"
```

### Persistent Dashboards
Store dashboards in Git:
```bash
helm install grafana grafana/grafana \
  --set-file dashboards.default.cost-optimizer=dashboards/cost-optimizer.json
```
