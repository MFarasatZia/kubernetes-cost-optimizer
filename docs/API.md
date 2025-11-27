# Cost Optimizer API Documentation

## Base URL

```
http://cost-optimizer.your-domain.com/api/v1
```

## Authentication

Currently, the API is open without authentication. In production, implement JWT or OAuth2.

## Health Check Endpoints

### Health Status
**GET** `/health`

Simple health check endpoint.

**Response:**
```json
{
  "status": "healthy",
  "timestamp": "2024-01-15T10:30:00.000Z"
}
```

### Readiness Status
**GET** `/ready`

Readiness check for load balancers and orchestration systems.

**Response:**
```json
{
  "status": "ready",
  "timestamp": "2024-01-15T10:30:00.000Z"
}
```

## API Endpoints

### 1. Perform Cost Analysis
**GET/POST** `/analyze`

Trigger a comprehensive cost analysis of the cluster.

**Response:**
```json
{
  "timestamp": "2024-01-15T10:30:00.000Z",
  "status": "success",
  "analysis": {
    "cluster_name": "production-cluster",
    "total_nodes": 10,
    "total_pods": 125,
    "recommendations": [
      {
        "type": "cpu_over_allocation",
        "severity": "high",
        "count": 5,
        "description": "5 pods are requesting more CPU than they utilize",
        "potential_savings": 450,
        "affected_pods": ["app-1", "app-2", "api-service"]
      }
    ],
    "total_potential_monthly_savings": 1375,
    "cluster_health_score": 78.5
  }
}
```

### 2. Get Pod Metrics
**GET** `/pods`

Retrieve pod resource metrics and utilization statistics.

**Response:**
```json
{
  "total_pods": 125,
  "pods_with_issues": 17,
  "cpu_utilization": 45.2,
  "memory_utilization": 62.8
}
```

### 3. Get Node Metrics
**GET** `/nodes`

Retrieve node resource metrics and utilization statistics.

**Response:**
```json
{
  "total_nodes": 10,
  "idle_nodes": 2,
  "node_utilization": 68.5,
  "average_cpu_per_node": 45.2,
  "average_memory_per_node": 62.8
}
```

### 4. Get Recommendations
**GET** `/recommendations`

Get cost optimization recommendations with optional filtering.

**Query Parameters:**
- `type` (optional): Filter by recommendation type
  - Possible values: `cpu_over_allocation`, `memory_over_allocation`, `idle_nodes`, `unused_persistent_volumes`
- `severity` (optional): Filter by severity
  - Possible values: `low`, `medium`, `high`

**Example Requests:**
```bash
# Get all recommendations
curl http://localhost:8080/api/v1/recommendations

# Get only high-severity recommendations
curl http://localhost:8080/api/v1/recommendations?severity=high

# Get only CPU over-allocation recommendations
curl http://localhost:8080/api/v1/recommendations?type=cpu_over_allocation

# Combine filters
curl http://localhost:8080/api/v1/recommendations?type=memory_over_allocation&severity=high
```

**Response:**
```json
{
  "timestamp": "2024-01-15T10:30:00.000Z",
  "total_count": 12,
  "recommendations": [
    {
      "type": "memory_over_allocation",
      "severity": "medium",
      "count": 12,
      "description": "12 pods are requesting more memory than they utilize",
      "potential_savings": 600,
      "affected_pods": ["worker-1", "worker-2", "cache-service"]
    }
  ]
}
```

### 5. Get Potential Savings
**GET** `/savings`

Get estimated cost savings from implementing recommendations.

**Response:**
```json
{
  "monthly_savings": "$1,375",
  "annual_savings": "$16,500",
  "currency": "USD",
  "timestamp": "2024-01-15T10:30:00.000Z"
}
```

### 6. Generate Report
**GET** `/report`

Generate a comprehensive cost optimization report in JSON format.

**Response:**
```json
{
  "title": "Kubernetes Cost Optimization Report",
  "generated_at": "2024-01-15T10:30:00.000Z",
  "analysis_results": {
    "timestamp": "2024-01-15T10:30:00.000Z",
    "status": "success",
    "analysis": { /* full analysis data */ }
  },
  "summary": {
    "total_recommendations": 4,
    "critical_issues": 2,
    "monthly_savings_potential": "$1,375",
    "annual_savings_potential": "$16,500"
  }
}
```

### 7. API Health
**GET** `/health`

Get detailed API status and component health.

**Response:**
```json
{
  "api_status": "operational",
  "prometheus_status": "connected",
  "version": "1.0.0",
  "timestamp": "2024-01-15T10:30:00.000Z"
}
```

## Metrics Endpoint

### Prometheus Metrics
**GET** `/metrics`

Prometheus-compatible metrics endpoint for scraping.

**Response Format:** Prometheus text format

**Metrics Available:**
- `cost_optimizer_analysis_runs_total` - Total number of analyses
- `cost_optimizer_recommendations_total` - Recommendations by type
- `cost_optimizer_potential_savings` - Potential savings by metric type
- `cost_optimizer_analysis_duration_seconds` - Analysis execution time
- `cost_optimizer_api_requests_total` - API request counts by method/endpoint

## Error Responses

### 404 Not Found
```json
{
  "error": "Endpoint not found"
}
```

### 500 Internal Server Error
```json
{
  "error": "Internal server error"
}
```

## Rate Limiting

Currently not implemented. Should be added in production with:
- Rate limiting per IP
- Rate limiting per API key (after authentication)
- Different limits for different endpoints

## Pagination

Not currently implemented. For large datasets, implement pagination using:
- `limit` parameter (max results per page)
- `offset` parameter (starting position)

## Versioning

API versioning is handled through the URL path:
- Current version: `/api/v1/`
- Future versions: `/api/v2/`, `/api/v3/`, etc.

## Response Format

All responses are in JSON format with timestamps in ISO 8601 format.

## Best Practices

1. **Polling**: For continuous monitoring, poll `/analyze` every 5-10 minutes
2. **Caching**: Cache responses for 5 minutes to reduce server load
3. **Error Handling**: Always check HTTP status codes and handle errors gracefully
4. **Monitoring**: Monitor API response times and error rates
5. **Timeouts**: Set client timeouts to at least 30 seconds for `/analyze`

## Example Usage

### Python
```python
import requests
import json

BASE_URL = "http://localhost:8080/api/v1"

# Get high-severity recommendations
response = requests.get(f"{BASE_URL}/recommendations?severity=high")
recommendations = response.json()
print(json.dumps(recommendations, indent=2))

# Get potential savings
response = requests.get(f"{BASE_URL}/savings")
savings = response.json()
print(f"Monthly Savings: {savings['monthly_savings']}")
```

### cURL
```bash
# Get all recommendations
curl http://localhost:8080/api/v1/recommendations | jq

# Get potential savings
curl http://localhost:8080/api/v1/savings | jq

# Get full report
curl http://localhost:8080/api/v1/report | jq
```

## Webhook Integration (Future)

POST `/webhooks/cost-alerts` - Receive cost optimization alerts
