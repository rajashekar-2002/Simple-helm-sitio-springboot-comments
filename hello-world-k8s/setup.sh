#!/bin/bash
# =============================================================================
# setup.sh - Complete setup script for Hello World K8s deployment
# =============================================================================
#
# This script installs all required tools and deploys the app.
# Run on Ubuntu 22.04+ with at least 4GB RAM.
#
# LESSON LEARNED: Always check RAM before deploying!
# Spring Boot + Kind + Istio needs at least 4GB RAM.
# We ran into cluster crashes on a 3.6GB machine!
# =============================================================================

set -e  # Exit on any error

echo "============================================"
echo " Hello World K8s Setup"
echo "============================================"

# Check RAM
TOTAL_RAM=$(free -m | awk '/^Mem:/{print $2}')
if [ "$TOTAL_RAM" -lt 4000 ]; then
    echo "WARNING: Less than 4GB RAM detected ($TOTAL_RAM MB)"
    echo "Recommend at least 4GB RAM for stable operation"
    read -p "Continue anyway? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

# ============================================
# Step 1: Install Docker
# ============================================
echo ""
echo "Step 1: Installing Docker..."
if ! command -v docker &> /dev/null; then
    sudo apt-get update -y
    sudo apt-get install -y docker.io
    sudo systemctl start docker
    sudo systemctl enable docker
    sudo usermod -aG docker $USER
    newgrp docker
    echo "Docker installed successfully!"
else
    echo "Docker already installed: $(docker --version)"
fi

# ============================================
# Step 2: Install kubectl
# ============================================
echo ""
echo "Step 2: Installing kubectl..."
if ! command -v kubectl &> /dev/null; then
    curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
    sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
    rm kubectl
    echo "kubectl installed: $(kubectl version --client --short)"
else
    echo "kubectl already installed: $(kubectl version --client --short)"
fi

# ============================================
# Step 3: Install Kind
# ============================================
echo ""
echo "Step 3: Installing Kind..."
if ! command -v kind &> /dev/null; then
    curl -Lo ./kind https://kind.sigs.k8s.io/dl/v0.22.0/kind-linux-amd64
    chmod +x ./kind
    sudo mv ./kind /usr/local/bin/kind
    echo "Kind installed: $(kind version)"
else
    echo "Kind already installed: $(kind version)"
fi

# ============================================
# Step 4: Install Helm
# ============================================
echo ""
echo "Step 4: Installing Helm..."
if ! command -v helm &> /dev/null; then
    curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
    echo "Helm installed: $(helm version --short)"
else
    echo "Helm already installed: $(helm version --short)"
fi

# ============================================
# Step 5: Install Istio
# ============================================
echo ""
echo "Step 5: Installing Istio CLI..."
if ! command -v istioctl &> /dev/null; then
    curl -L https://istio.io/downloadIstio | sh -
    ISTIO_DIR=$(ls -d istio-* | head -1)
    export PATH=$PWD/$ISTIO_DIR/bin:$PATH
    echo "export PATH=$PWD/$ISTIO_DIR/bin:\$PATH" >> ~/.bashrc
    echo "Istio CLI installed: $(istioctl version --remote=false)"
else
    echo "Istio CLI already installed: $(istioctl version --remote=false)"
fi

# ============================================
# Step 6: Create Kind Cluster
# ============================================
echo ""
echo "Step 6: Creating Kind cluster..."
if ! kind get clusters | grep -q "hello-world"; then
    cat > /tmp/kind-cluster.yaml << 'EOF'
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
name: hello-world
nodes:
  - role: control-plane
  - role: worker
  - role: worker
EOF
    kind create cluster --config /tmp/kind-cluster.yaml
    echo "Kind cluster created!"
else
    echo "Kind cluster already exists"
fi

kubectl get nodes

# ============================================
# Step 7: Install Istio on cluster
# ============================================
echo ""
echo "Step 7: Installing Istio on cluster..."
istioctl install --set profile=demo -y
kubectl get pods -n istio-system

# ============================================
# Step 8: Install Observability stack
# ============================================
echo ""
echo "Step 8: Installing observability stack..."
ISTIO_DIR=$(ls -d ~/istio-* 2>/dev/null | head -1 || ls -d ./istio-* | head -1)
kubectl apply -f $ISTIO_DIR/samples/addons/prometheus.yaml
kubectl apply -f $ISTIO_DIR/samples/addons/grafana.yaml
kubectl apply -f $ISTIO_DIR/samples/addons/jaeger.yaml
kubectl apply -f $ISTIO_DIR/samples/addons/kiali.yaml
echo "Waiting for observability stack..."
kubectl wait --for=condition=ready pod -l app=prometheus -n istio-system --timeout=120s
echo "Observability stack ready!"

# ============================================
# Step 9: Create namespaces with Istio injection
# ============================================
echo ""
echo "Step 9: Creating namespaces..."
kubectl create namespace apps --dry-run=client -o yaml | kubectl apply -f -

# LESSON LEARNED: Label namespace BEFORE deploying pods!
# If you label after, existing pods won't have Istio sidecar injected.
# You'd need to restart all pods: kubectl rollout restart deployment -n apps
kubectl label namespace apps istio-injection=enabled --overwrite

# ============================================
# Step 10: Deploy via Helm
# ============================================
echo ""
echo "Step 10: Deploying Hello World via Helm..."
helm upgrade --install hello-world ./helm/hello-world

echo ""
echo "Waiting for pods to be ready..."
kubectl wait --for=condition=ready pod -l app=hello-world -n apps --timeout=300s

echo ""
echo "============================================"
echo " Deployment Complete!"
echo "============================================"
kubectl get pods -n apps
kubectl get svc -n apps

echo ""
echo "To access the app, run:"
echo "  kubectl port-forward svc/hello-world -n apps 8080:8080 --address 0.0.0.0 &"
echo ""
echo "Observability:"
echo "  kubectl port-forward svc/kiali -n istio-system 20001:20001 --address 0.0.0.0 &"
echo "  kubectl port-forward svc/grafana -n istio-system 3000:3000 --address 0.0.0.0 &"
echo "  kubectl port-forward svc/tracing -n istio-system 16686:80 --address 0.0.0.0 &"
echo "  kubectl port-forward svc/prometheus -n istio-system 9090:9090 --address 0.0.0.0 &"
