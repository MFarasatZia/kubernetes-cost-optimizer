#!/bin/bash

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
PROMETHEUS_NAMESPACE="monitoring"
COST_OPTIMIZER_NAMESPACE="cost-optimizer"
CHART_DIR="./helm-charts"

# Functions
print_header() {
    echo -e "${GREEN}================================${NC}"
    echo -e "${GREEN}$1${NC}"
    echo -e "${GREEN}================================${NC}"
}

print_info() {
    echo -e "${YELLOW}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

check_prerequisites() {
    print_header "Checking Prerequisites"

    # Check kubectl
    if ! command -v kubectl &> /dev/null; then
        print_error "kubectl is not installed"
        exit 1
    fi
    print_success "kubectl found"

    # Check helm
    if ! command -v helm &> /dev/null; then
        print_error "helm is not installed"
        exit 1
    fi
    print_success "helm found"

    # Check cluster connectivity
    if ! kubectl cluster-info &> /dev/null; then
        print_error "Cannot connect to Kubernetes cluster"
        exit 1
    fi
    print_success "Connected to Kubernetes cluster"
}

create_namespaces() {
    print_header "Creating Namespaces"

    if kubectl get namespace $PROMETHEUS_NAMESPACE &> /dev/null; then
        print_info "Namespace $PROMETHEUS_NAMESPACE already exists"
    else
        kubectl create namespace $PROMETHEUS_NAMESPACE
        print_success "Created namespace $PROMETHEUS_NAMESPACE"
    fi

    if kubectl get namespace $COST_OPTIMIZER_NAMESPACE &> /dev/null; then
        print_info "Namespace $COST_OPTIMIZER_NAMESPACE already exists"
    else
        kubectl create namespace $COST_OPTIMIZER_NAMESPACE
        print_success "Created namespace $COST_OPTIMIZER_NAMESPACE"
    fi
}

add_helm_repos() {
    print_header "Adding Helm Repositories"

    print_info "Adding prometheus-community helm repo..."
    helm repo add prometheus-community https://prometheus-community.github.io/helm-charts || true

    print_info "Adding grafana helm repo..."
    helm repo add grafana https://grafana.github.io/helm-charts || true

    print_info "Updating helm repositories..."
    helm repo update
    print_success "Helm repositories updated"
}

deploy_prometheus() {
    print_header "Deploying Prometheus"

    if helm list -n $PROMETHEUS_NAMESPACE | grep -q prometheus; then
        print_info "Prometheus is already deployed, upgrading..."
        helm upgrade prometheus $CHART_DIR/prometheus \
            --namespace $PROMETHEUS_NAMESPACE \
            --values $CHART_DIR/prometheus/values.yaml
    else
        print_info "Deploying Prometheus..."
        helm install prometheus $CHART_DIR/prometheus \
            --namespace $PROMETHEUS_NAMESPACE \
            --values $CHART_DIR/prometheus/values.yaml
    fi

    print_success "Prometheus deployment initiated"
}

deploy_grafana() {
    print_header "Deploying Grafana"

    # Create secrets
    print_info "Creating Grafana secrets..."
    kubectl create secret generic grafana-credentials \
        --from-literal=admin-user=admin \
        --from-literal=admin-password=SecurePassword123 \
        -n $PROMETHEUS_NAMESPACE \
        --dry-run=client -o yaml | kubectl apply -f -

    if helm list -n $PROMETHEUS_NAMESPACE | grep -q grafana; then
        print_info "Grafana is already deployed, upgrading..."
        helm upgrade grafana $CHART_DIR/grafana \
            --namespace $PROMETHEUS_NAMESPACE \
            --values $CHART_DIR/grafana/values.yaml
    else
        print_info "Deploying Grafana..."
        helm install grafana $CHART_DIR/grafana \
            --namespace $PROMETHEUS_NAMESPACE \
            --values $CHART_DIR/grafana/values.yaml
    fi

    print_success "Grafana deployment initiated"
}

deploy_cost_optimizer() {
    print_header "Deploying Cost Optimizer"

    if helm list -n $COST_OPTIMIZER_NAMESPACE | grep -q cost-optimizer; then
        print_info "Cost Optimizer is already deployed, upgrading..."
        helm upgrade cost-optimizer $CHART_DIR/cost-optimizer \
            --namespace $COST_OPTIMIZER_NAMESPACE \
            --values $CHART_DIR/cost-optimizer/values.yaml
    else
        print_info "Deploying Cost Optimizer..."
        helm install cost-optimizer $CHART_DIR/cost-optimizer \
            --namespace $COST_OPTIMIZER_NAMESPACE \
            --values $CHART_DIR/cost-optimizer/values.yaml
    fi

    print_success "Cost Optimizer deployment initiated"
}

wait_for_deployments() {
    print_header "Waiting for Deployments"

    print_info "Waiting for Prometheus..."
    kubectl wait --for=condition=ready pod \
        -l app.kubernetes.io/name=prometheus \
        -n $PROMETHEUS_NAMESPACE \
        --timeout=300s || print_error "Prometheus failed to start"

    print_info "Waiting for Grafana..."
    kubectl wait --for=condition=ready pod \
        -l app.kubernetes.io/name=grafana \
        -n $PROMETHEUS_NAMESPACE \
        --timeout=300s || print_error "Grafana failed to start"

    print_info "Waiting for Cost Optimizer..."
    kubectl wait --for=condition=ready pod \
        -l app=cost-optimizer \
        -n $COST_OPTIMIZER_NAMESPACE \
        --timeout=300s || print_error "Cost Optimizer failed to start"

    print_success "All deployments are ready!"
}

print_access_info() {
    print_header "Access Information"

    echo ""
    echo "To access the services, use port forwarding:"
    echo ""
    echo -e "${YELLOW}Prometheus:${NC}"
    echo "  kubectl port-forward -n monitoring svc/prometheus-server 9090:80"
    echo "  Access at: http://localhost:9090"
    echo ""
    echo -e "${YELLOW}Grafana:${NC}"
    echo "  kubectl port-forward -n monitoring svc/grafana 3000:80"
    echo "  Access at: http://localhost:3000"
    echo "  Username: admin"
    echo "  Password: SecurePassword123"
    echo ""
    echo -e "${YELLOW}Cost Optimizer API:${NC}"
    echo "  kubectl port-forward -n cost-optimizer svc/cost-optimizer 8080:80"
    echo "  Access at: http://localhost:8080/api/v1/"
    echo ""
}

main() {
    print_header "Kubernetes Cost Optimizer - Deployment Script"

    check_prerequisites
    create_namespaces
    add_helm_repos
    deploy_prometheus
    deploy_grafana
    deploy_cost_optimizer
    wait_for_deployments
    print_access_info

    print_success "Deployment completed successfully!"
}

# Run main function
main "$@"
