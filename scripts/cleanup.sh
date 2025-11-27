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

print_warning() {
    echo -e "${RED}[WARNING]${NC} $1"
}

confirm() {
    local prompt="$1"
    local response

    while true; do
        read -p "$(echo -e ${YELLOW}$prompt${NC})" response
        case "$response" in
            [yY][eE][sS]|[yY])
                return 0
                ;;
            [nN][oO]|[nN])
                return 1
                ;;
            *)
                echo "Please answer yes or no."
                ;;
        esac
    done
}

uninstall_helm_releases() {
    print_header "Uninstalling Helm Releases"

    print_info "Checking for Prometheus release..."
    if helm list -n $PROMETHEUS_NAMESPACE | grep -q prometheus; then
        print_warning "Uninstalling Prometheus..."
        helm uninstall prometheus -n $PROMETHEUS_NAMESPACE
        print_success "Prometheus uninstalled"
    else
        print_info "Prometheus not found"
    fi

    print_info "Checking for Grafana release..."
    if helm list -n $PROMETHEUS_NAMESPACE | grep -q grafana; then
        print_warning "Uninstalling Grafana..."
        helm uninstall grafana -n $PROMETHEUS_NAMESPACE
        print_success "Grafana uninstalled"
    else
        print_info "Grafana not found"
    fi

    print_info "Checking for Cost Optimizer release..."
    if helm list -n $COST_OPTIMIZER_NAMESPACE | grep -q cost-optimizer; then
        print_warning "Uninstalling Cost Optimizer..."
        helm uninstall cost-optimizer -n $COST_OPTIMIZER_NAMESPACE
        print_success "Cost Optimizer uninstalled"
    else
        print_info "Cost Optimizer not found"
    fi
}

delete_namespaces() {
    print_header "Deleting Namespaces"

    print_info "Checking for monitoring namespace..."
    if kubectl get namespace $PROMETHEUS_NAMESPACE &> /dev/null; then
        print_warning "Deleting namespace $PROMETHEUS_NAMESPACE..."
        kubectl delete namespace $PROMETHEUS_NAMESPACE
        print_success "Namespace $PROMETHEUS_NAMESPACE deleted"
    else
        print_info "Namespace $PROMETHEUS_NAMESPACE not found"
    fi

    print_info "Checking for cost-optimizer namespace..."
    if kubectl get namespace $COST_OPTIMIZER_NAMESPACE &> /dev/null; then
        print_warning "Deleting namespace $COST_OPTIMIZER_NAMESPACE..."
        kubectl delete namespace $COST_OPTIMIZER_NAMESPACE
        print_success "Namespace $COST_OPTIMIZER_NAMESPACE deleted"
    else
        print_info "Namespace $COST_OPTIMIZER_NAMESPACE not found"
    fi
}

delete_pvcs() {
    print_header "Cleaning up Persistent Volume Claims"

    print_info "Looking for orphaned PVCs..."
    if kubectl get pvc -A | grep -q cost-optimizer; then
        print_warning "Deleting Cost Optimizer PVCs..."
        kubectl delete pvc -n $COST_OPTIMIZER_NAMESPACE --all || true
        print_success "Cost Optimizer PVCs deleted"
    fi

    if kubectl get pvc -A | grep -q monitoring; then
        print_warning "Deleting monitoring PVCs..."
        kubectl delete pvc -n $PROMETHEUS_NAMESPACE --all || true
        print_success "Monitoring PVCs deleted"
    fi
}

main() {
    print_header "Kubernetes Cost Optimizer - Cleanup Script"

    echo ""
    echo "This script will remove all components deployed by the Cost Optimizer."
    echo ""

    if ! confirm "Do you want to proceed with cleanup? (yes/no): "; then
        print_info "Cleanup cancelled"
        exit 0
    fi

    uninstall_helm_releases
    delete_pvcs
    delete_namespaces

    print_success "Cleanup completed successfully!"
    echo ""
    echo "All Cost Optimizer components have been removed from your cluster."
}

# Run main function
main "$@"
