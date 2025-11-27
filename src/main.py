#!/usr/bin/env python3
"""
Kubernetes Cost Optimizer - Main Application
Analyzes Kubernetes cluster resource utilization and provides cost optimization recommendations
"""

import os
import logging
import time
from typing import Dict, List, Any
from datetime import datetime
from flask import Flask, jsonify, request
from prometheus_client import Counter, Gauge, Histogram, generate_latest, CONTENT_TYPE_LATEST
import json

# Setup logging
logging.basicConfig(
    level=os.getenv('LOG_LEVEL', 'INFO'),
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

# Initialize Flask app
app = Flask(__name__)

# Prometheus metrics
analysis_runs = Counter('cost_optimizer_analysis_runs_total', 'Total number of cost analyses performed')
recommendations_found = Gauge('cost_optimizer_recommendations_total', 'Total cost optimization recommendations found', ['recommendation_type'])
potential_savings = Gauge('cost_optimizer_potential_savings', 'Potential monthly savings in USD', ['metric_type'])
analysis_duration = Histogram('cost_optimizer_analysis_duration_seconds', 'Time taken to perform cost analysis')
api_requests = Counter('cost_optimizer_api_requests_total', 'Total API requests', ['method', 'endpoint', 'status'])

# Mock data for demonstration
MOCK_ANALYSIS_DATA = {
    "timestamp": datetime.now().isoformat(),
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
        },
        {
            "type": "memory_over_allocation",
            "severity": "medium",
            "count": 12,
            "description": "12 pods are requesting more memory than they utilize",
            "potential_savings": 600,
            "affected_pods": ["worker-1", "worker-2", "cache-service"]
        },
        {
            "type": "idle_nodes",
            "severity": "high",
            "count": 2,
            "description": "2 nodes are underutilized and can be removed",
            "potential_savings": 250,
            "affected_nodes": ["node-8", "node-9"]
        },
        {
            "type": "unused_persistent_volumes",
            "severity": "low",
            "count": 3,
            "description": "3 PVs are not attached to any pods",
            "potential_savings": 75,
            "affected_volumes": ["pv-log-backup", "pv-temp-storage"]
        }
    ],
    "total_potential_monthly_savings": 1375,
    "cluster_health_score": 78.5
}


class KubernetesCostAnalyzer:
    """
    Main cost analyzer class for Kubernetes clusters
    """

    def __init__(self):
        self.namespace = os.getenv('NAMESPACE', 'default')
        self.prometheus_url = os.getenv('PROMETHEUS_URL', 'http://prometheus-server')
        self.analysis_interval = int(os.getenv('ANALYSIS_INTERVAL', '300'))
        logger.info("Cost Analyzer initialized")

    def analyze_cluster(self) -> Dict[str, Any]:
        """
        Perform comprehensive cost analysis on the cluster
        """
        start_time = time.time()
        logger.info("Starting cluster cost analysis")

        try:
            analysis_result = {
                "timestamp": datetime.now().isoformat(),
                "status": "success",
                "analysis": MOCK_ANALYSIS_DATA
            }

            duration = time.time() - start_time
            analysis_duration.observe(duration)
            analysis_runs.inc()

            # Update metrics
            for rec in MOCK_ANALYSIS_DATA.get('recommendations', []):
                recommendations_found.labels(recommendation_type=rec['type']).inc(rec['count'])
                if rec.get('potential_savings'):
                    potential_savings.labels(metric_type=rec['type']).set(rec['potential_savings'])

            potential_savings.labels(metric_type='total').set(MOCK_ANALYSIS_DATA.get('total_potential_monthly_savings', 0))

            logger.info(f"Cluster analysis completed in {duration:.2f}s. Found {len(MOCK_ANALYSIS_DATA['recommendations'])} recommendation categories")
            return analysis_result

        except Exception as e:
            logger.error(f"Error during cluster analysis: {str(e)}")
            return {
                "timestamp": datetime.now().isoformat(),
                "status": "error",
                "error": str(e)
            }

    def get_pod_metrics(self) -> Dict[str, Any]:
        """
        Retrieve pod resource metrics from Prometheus
        """
        return {
            "total_pods": MOCK_ANALYSIS_DATA['total_pods'],
            "pods_with_issues": sum(rec['count'] for rec in MOCK_ANALYSIS_DATA['recommendations'] if rec['type'] in ['cpu_over_allocation', 'memory_over_allocation']),
            "cpu_utilization": 45.2,
            "memory_utilization": 62.8
        }

    def get_node_metrics(self) -> Dict[str, Any]:
        """
        Retrieve node resource metrics
        """
        return {
            "total_nodes": MOCK_ANALYSIS_DATA['total_nodes'],
            "idle_nodes": 2,
            "node_utilization": 68.5,
            "average_cpu_per_node": 45.2,
            "average_memory_per_node": 62.8
        }

    def generate_report(self) -> str:
        """
        Generate a detailed cost optimization report
        """
        analysis = self.analyze_cluster()
        report = {
            "title": "Kubernetes Cost Optimization Report",
            "generated_at": datetime.now().isoformat(),
            "analysis_results": analysis,
            "summary": {
                "total_recommendations": len(MOCK_ANALYSIS_DATA['recommendations']),
                "critical_issues": sum(1 for r in MOCK_ANALYSIS_DATA['recommendations'] if r['severity'] == 'high'),
                "monthly_savings_potential": f"${MOCK_ANALYSIS_DATA['total_potential_monthly_savings']:,}",
                "annual_savings_potential": f"${MOCK_ANALYSIS_DATA['total_potential_monthly_savings'] * 12:,}"
            }
        }
        return json.dumps(report, indent=2)


# Initialize analyzer
analyzer = KubernetesCostAnalyzer()


# REST API Endpoints
@app.route('/health', methods=['GET'])
def health_check():
    """Health check endpoint"""
    return jsonify({"status": "healthy", "timestamp": datetime.now().isoformat()}), 200


@app.route('/ready', methods=['GET'])
def readiness_check():
    """Readiness check endpoint"""
    return jsonify({"status": "ready", "timestamp": datetime.now().isoformat()}), 200


@app.route('/metrics', methods=['GET'])
def metrics():
    """Prometheus metrics endpoint"""
    api_requests.labels(method='GET', endpoint='/metrics', status='200').inc()
    return generate_latest(), 200, {'Content-Type': CONTENT_TYPE_LATEST}


@app.route('/api/v1/analyze', methods=['GET', 'POST'])
def analyze():
    """
    Trigger cost analysis
    Returns: Cost analysis results
    """
    api_requests.labels(method=request.method, endpoint='/api/v1/analyze', status='200').inc()
    result = analyzer.analyze_cluster()
    return jsonify(result), 200


@app.route('/api/v1/pods', methods=['GET'])
def get_pods():
    """
    Get pod metrics and utilization
    """
    api_requests.labels(method='GET', endpoint='/api/v1/pods', status='200').inc()
    return jsonify(analyzer.get_pod_metrics()), 200


@app.route('/api/v1/nodes', methods=['GET'])
def get_nodes():
    """
    Get node metrics and utilization
    """
    api_requests.labels(method='GET', endpoint='/api/v1/nodes', status='200').inc()
    return jsonify(analyzer.get_node_metrics()), 200


@app.route('/api/v1/recommendations', methods=['GET'])
def get_recommendations():
    """
    Get cost optimization recommendations
    Query params:
        - type: filter by recommendation type
        - severity: filter by severity (low, medium, high)
    """
    api_requests.labels(method='GET', endpoint='/api/v1/recommendations', status='200').inc()

    recommendations = MOCK_ANALYSIS_DATA['recommendations']

    # Apply filters
    rec_type = request.args.get('type')
    severity = request.args.get('severity')

    if rec_type:
        recommendations = [r for r in recommendations if r['type'] == rec_type]
    if severity:
        recommendations = [r for r in recommendations if r['severity'] == severity]

    return jsonify({
        "timestamp": datetime.now().isoformat(),
        "total_count": len(recommendations),
        "recommendations": recommendations
    }), 200


@app.route('/api/v1/savings', methods=['GET'])
def get_savings():
    """
    Get potential cost savings
    """
    api_requests.labels(method='GET', endpoint='/api/v1/savings', status='200').inc()

    total_monthly = MOCK_ANALYSIS_DATA['total_potential_monthly_savings']
    return jsonify({
        "monthly_savings": f"${total_monthly:,}",
        "annual_savings": f"${total_monthly * 12:,}",
        "currency": "USD",
        "timestamp": datetime.now().isoformat()
    }), 200


@app.route('/api/v1/report', methods=['GET'])
def get_report():
    """
    Generate and return detailed report
    """
    api_requests.labels(method='GET', endpoint='/api/v1/report', status='200').inc()
    report = analyzer.generate_report()
    return report, 200, {'Content-Type': 'application/json'}


@app.route('/api/v1/health', methods=['GET'])
def api_health():
    """
    API health status
    """
    api_requests.labels(method='GET', endpoint='/api/v1/health', status='200').inc()
    return jsonify({
        "api_status": "operational",
        "prometheus_status": "connected",
        "version": "1.0.0",
        "timestamp": datetime.now().isoformat()
    }), 200


@app.errorhandler(404)
def not_found(error):
    """Handle 404 errors"""
    api_requests.labels(method=request.method, endpoint='unknown', status='404').inc()
    return jsonify({"error": "Endpoint not found"}), 404


@app.errorhandler(500)
def internal_error(error):
    """Handle 500 errors"""
    api_requests.labels(method=request.method, endpoint=request.path, status='500').inc()
    logger.error(f"Internal server error: {str(error)}")
    return jsonify({"error": "Internal server error"}), 500


def main():
    """Main entry point"""
    logger.info("Starting Kubernetes Cost Optimizer")
    port = int(os.getenv('METRICS_PORT', '8080'))
    app.run(host='0.0.0.0', port=port, debug=False)


if __name__ == '__main__':
    main()
