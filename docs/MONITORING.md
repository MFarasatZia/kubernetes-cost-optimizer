# Monitoring and Alerting Guide

## Overview

This guide covers how to set up comprehensive monitoring and alerting for your Kubernetes Cost Optimizer deployment.

## Prometheus Metrics

### Available Metrics

#### Cost Optimizer Metrics

```
# Analysis metrics
cost_optimizer_analysis_runs_total
  Type: Counter
  Description: Total number of cost analyses performed
  Labels: none

# Recommendations
cost_optimizer_recommendations_total
  Type: Gauge
  Description: Total recommendations found
  Labels: recommendation_type (cpu_over_allocation, memory_over_allocation, etc)

# Potential savings
cost_optimizer_potential_savings
  Type: Gauge
  Description: Potential monthly savings in USD
  Labels: metric_type (cpu, memory, storage, total)

# Analysis duration
cost_optimizer_analysis_duration_seconds
  Type: Histogram
  Description: Time taken to perform analysis
  Labels: none
  Buckets: 0.5, 1, 2, 5, 10, 30 seconds

# API requests
cost_optimizer_api_requests_total
  Type: Counter
  Description: Total API requests
  Labels: method (GET, POST), endpoint, status
```

### Querying Metrics

#### PromQL Examples

```promql
# Total analysis runs (last 24 hours)
increase(cost_optimizer_analysis_runs_total[24h])

# Average recommendations per analysis
avg(cost_optimizer_recommendations_total)

# Total potential savings
cost_optimizer_potential_savings{metric_type="total"}

# Analysis success rate
rate(cost_optimizer_api_requests_total{status="200"}[5m])
```

## Alert Rules

### Creating Prometheus Alerts

1. **Edit alert rules ConfigMap**

```yaml
# helm-charts/prometheus/values.yaml
prometheus:
  serverFiles:
    alerting_rules.yaml:
      groups:
      - name: cost-optimizer
        interval: 30s
        rules:
        - alert: HighCPUOverAllocation
          expr: cost_optimizer_recommendations_total{recommendation_type="cpu_over_allocation"} > 5
          for: 15m
          annotations:
            summary: "High CPU over-allocation detected"
```

### Recommended Alerts

#### Critical Alerts (Page immediately)

```yaml
- alert: CostOptimizerDown
  expr: up{job="cost-optimizer"} == 0
  for: 5m
  severity: critical
  annotations:
    summary: "Cost Optimizer service is down"
    runbook: "docs/runbooks/cost-optimizer-down.md"

- alert: PrometheusDown
  expr: up{job="prometheus"} == 0
  for: 5m
  severity: critical
  annotations:
    summary: "Prometheus service is down"
```

#### Warning Alerts

```yaml
- alert: HighCPUOverAllocation
  expr: cost_optimizer_recommendations_total{type="cpu_over_allocation"} > 10
  for: 30m
  severity: warning
  annotations:
    summary: "{{ $value }} pods have CPU over-allocation issues"

- alert: HighMemoryOverAllocation
  expr: cost_optimizer_recommendations_total{type="memory_over_allocation"} > 15
  for: 30m
  severity: warning
  annotations:
    summary: "{{ $value }} pods have memory over-allocation issues"

- alert: IdleNodesDetected
  expr: cost_optimizer_recommendations_total{type="idle_nodes"} > 0
  for: 1h
  severity: warning
  annotations:
    summary: "{{ $value }} idle nodes detected in cluster"
```

#### Info Alerts

```yaml
- alert: HighPotentialSavings
  expr: cost_optimizer_potential_savings{metric_type="total"} > 1000
  for: 1h
  severity: info
  annotations:
    summary: "Potential monthly savings: ${{ $value }}"
```

## Notification Channels

### Email Notifications

**Configuration:**

```yaml
# values file
alertmanager:
  config:
    route:
      receiver: 'default-email'
    receivers:
    - name: 'default-email'
      email_configs:
      - to: 'team@example.com'
        from: 'alerts@example.com'
        smarthost: 'smtp.example.com:587'
        auth_username: 'alerts@example.com'
        auth_password: 'password'
```

**Template Example:**

```
Subject: Cost Optimizer Alert - {{ .GroupLabels.alertname }}

Alert Details:
{{ range .Alerts }}
Severity: {{ .Labels.severity }}
Service: {{ .Labels.job }}
Message: {{ .Annotations.summary }}
{{ end }}

Check dashboard: https://grafana.example.com/d/cost-optimizer
```

### Slack Integration

**Step 1: Create Slack Webhook**

1. Go to Slack Workspace Settings
2. Create Incoming Webhook
3. Copy Webhook URL

**Step 2: Configure AlertManager**

```yaml
alertmanager:
  config:
    route:
      receiver: 'slack'
    receivers:
    - name: 'slack'
      slack_configs:
      - api_url: 'https://hooks.slack.com/services/YOUR/WEBHOOK/URL'
        channel: '#cost-alerts'
        title: 'Cost Optimizer Alert'
        text: '{{ range .Alerts }}{{ .Annotations.summary }}{{ end }}'
```

**Step 3: Slack Message Template**

```
:warning: Cost Optimizer Alert
*Alert:* {{ .GroupLabels.alertname }}
*Severity:* {{ .Labels.severity }}
*Service:* {{ .Labels.job }}
*Message:* {{ .Annotations.summary }}
*Runbook:* {{ .Annotations.runbook }}
```

### PagerDuty Integration

**Configuration:**

```yaml
alertmanager:
  config:
    receivers:
    - name: 'pagerduty'
      pagerduty_configs:
      - service_key: 'YOUR-SERVICE-KEY'
        description: '{{ .GroupLabels.alertname }}'
        client: 'Prometheus'
```

### Webhook Integration

**Configuration:**

```yaml
alertmanager:
  config:
    receivers:
    - name: 'webhook'
      webhook_configs:
      - url: 'https://your-app.com/webhooks/alerts'
        send_resolved: true
```

**Webhook Payload:**

```json
{
  "alerts": [
    {
      "status": "firing",
      "labels": {
        "alertname": "HighCPUOverAllocation",
        "severity": "warning"
      },
      "annotations": {
        "summary": "5 pods have CPU over-allocation"
      }
    }
  ]
}
```

## Grafana Alert Rules

### Creating Alert Rules in Grafana

1. Go to **Alerting** → **Alert rules**
2. Click **Create alert rule**
3. Configure:
   - Name: Clear, descriptive name
   - Condition: PromQL query
   - Evaluation: How often to check
   - For: Duration before triggering alert

### Example Alert Rule

```
Name: HighCPUOverAllocation
Condition: cost_optimizer_recommendations_total{recommendation_type="cpu_over_allocation"} > 10
Evaluate: Every 5 minutes
For: 15 minutes
Severity: Warning
```

### Alert Management

```bash
# View all alerts
kubectl get alertmanagerrules -A

# Describe specific alert
kubectl describe alertmanagerrule <name>

# Edit alert rules
kubectl edit alertmanagerrule <name>
```

## Logging and Debugging

### Container Logs

```bash
# Cost Optimizer logs
kubectl logs -n cost-optimizer -l app=cost-optimizer -f

# Prometheus logs
kubectl logs -n monitoring -l app.kubernetes.io/name=prometheus -f

# Grafana logs
kubectl logs -n monitoring -l app.kubernetes.io/name=grafana -f
```

### Debug Pod

```bash
# Create debug pod
kubectl run -it --rm debug --image=busybox --restart=Never -- sh

# Inside debug pod, test connectivity
wget http://cost-optimizer:80/health
wget http://prometheus-server:80/-/healthy
wget http://grafana:3000/api/health
```

### Metrics Inspection

```bash
# Port-forward to Prometheus
kubectl port-forward -n monitoring svc/prometheus-server 9090:80

# Access Prometheus UI at http://localhost:9090

# Look for metrics:
# - cost_optimizer_*
# - prometheus_*
# - node_*
# - container_*
```

## Custom Alerts

### Creating Custom Alert for Your Use Case

**Example: Alert when analysis fails**

```yaml
- alert: CostOptimizerAnalysisFailed
  expr: rate(cost_optimizer_api_requests_total{endpoint="/api/v1/analyze", status="500"}[5m]) > 0
  for: 5m
  annotations:
    summary: "Cost Optimizer analysis is failing"
    description: "Analysis endpoint returning 500 errors"
```

**Example: Alert on cost spike**

```yaml
- alert: CostSavingsPotentialSpike
  expr: (cost_optimizer_potential_savings{metric_type="total"} -
         cost_optimizer_potential_savings{metric_type="total"} offset 1h) > 500
  for: 30m
  annotations:
    summary: "Sudden increase in cost optimization opportunities detected"
    description: "Potential savings increased by ${{ $value }} in last hour"
```

## Monitoring Best Practices

### 1. Alert Tuning

- **Avoid alert fatigue** - Don't alert on every issue
- **Set meaningful thresholds** - Based on historical data
- **Adjust evaluation periods** - Balance responsiveness vs. stability
- **Use severity levels** - Critical, warning, info

### 2. Dashboard Design

- **Keep it simple** - Focus on key metrics
- **Use consistent time ranges** - 5m, 15m, 1h, 24h
- **Add context** - Include thresholds and baselines
- **Refresh rates** - Balance freshness vs. load (30-60s typical)

### 3. Metric Collection

- **Appropriate scrape intervals** - 30s is good default
- **Retention periods** - Balance storage vs. historical data needs
- **Label cardinality** - Avoid high-cardinality labels
- **Query optimization** - Use efficient PromQL queries

### 4. Runbooks

Create runbooks for alerts:

```markdown
# HighCPUOverAllocation

## Description
Multiple pods are requesting more CPU than they utilize.

## Impact
- Wasted infrastructure resources
- Higher cloud costs than necessary

## Investigation
1. Check which pods are affected
2. Review application performance metrics
3. Analyze actual vs. requested CPU

## Resolution
1. Reduce CPU requests in affected deployments
2. Monitor application after changes
3. Re-run cost analysis
```

## Monitoring Stack Health

### Health Checks

```bash
# Prometheus health
curl http://prometheus-server:9090/-/healthy

# Grafana health
curl http://grafana:3000/api/health

# Cost Optimizer health
curl http://cost-optimizer:8080/health
```

### Performance Monitoring

```promql
# Prometheus scrape duration
histogram_quantile(0.99, scrape_duration_seconds)

# Query evaluation time
histogram_quantile(0.99, prometheus_evaluator_duration_seconds)

# Grafana request latency
histogram_quantile(0.99, grafana_http_request_duration_seconds)
```

## Maintenance Tasks

### Regular Monitoring Checks

**Weekly:**
- Review alert logs
- Check disk space usage
- Verify backup completion

**Monthly:**
- Review alert thresholds
- Update runbooks
- Analyze metrics trends

**Quarterly:**
- Capacity planning review
- Retention policy assessment
- Performance optimization

## Troubleshooting

### Alerts Not Firing

1. Check Prometheus targets
2. Verify alert rules syntax
3. Test PromQL query manually
4. Check AlertManager config

### Missing Metrics

```bash
# List available metrics
curl http://prometheus:9090/api/v1/label/__name__/values | jq

# Check if metric exists
curl 'http://prometheus:9090/api/v1/query?query=cost_optimizer_analysis_runs_total'
```

### Alert Notifications Not Received

1. Test AlertManager connectivity
2. Verify receiver configuration
3. Check email/Slack credentials
4. Review AlertManager logs

## Dashboard Templates

See [GRAFANA_SETUP.md](./GRAFANA_SETUP.md) for dashboard templates and configuration.
