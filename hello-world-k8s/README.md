# Hello World - Production K8s Deployment

A production-grade Spring Boot Hello World app demonstrating all K8s best practices
learned from real debugging experience.

## Tech Stack
- **App**: Spring Boot 3.2 + Java 17
- **Container**: Docker (multi-stage build)
- **Orchestration**: Kubernetes (Kind)
- **Package Manager**: Helm
- **Service Mesh**: Istio
- **Observability**: Prometheus + Grafana + Jaeger + Kiali

## Prerequisites
- Ubuntu 22.04+ (or any Linux)
- Minimum **4GB RAM** (8GB recommended)
- Docker, kubectl, Kind, Helm, Istio CLI

## Quick Start

```bash
# Clone repo
git clone https://github.com/rajashekar-2002/hello-world-k8s.git
cd hello-world-k8s

# Run setup script (installs everything)
chmod +x setup.sh
./setup.sh
```

## Manual Setup

### 1. Create Kind Cluster
```bash
cat > kind-cluster.yaml << 'EOF'
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
name: hello-world
nodes:
  - role: control-plane
  - role: worker
  - role: worker
EOF
kind create cluster --config kind-cluster.yaml
```

### 2. Install Istio
```bash
istioctl install --set profile=demo -y
```

### 3. Install Observability
```bash
kubectl apply -f ~/istio-*/samples/addons/prometheus.yaml
kubectl apply -f ~/istio-*/samples/addons/grafana.yaml
kubectl apply -f ~/istio-*/samples/addons/jaeger.yaml
kubectl apply -f ~/istio-*/samples/addons/kiali.yaml
```

### 4. Create Namespace with Istio Injection
```bash
kubectl create namespace apps
# IMPORTANT: Label BEFORE deploying pods!
kubectl label namespace apps istio-injection=enabled
```

### 5. Deploy via Helm
```bash
helm upgrade --install hello-world ./helm/hello-world
kubectl get pods -n apps -w
```

### 6. Access App
```bash
# Direct access
kubectl port-forward svc/hello-world -n apps 8080:8080 --address 0.0.0.0 &

# Via Istio ingress (recommended)
kubectl port-forward svc/istio-ingressgateway -n istio-system 8888:80 --address 0.0.0.0 &
```

## API Endpoints

| Endpoint | Description |
|---|---|
| `GET /api/hello` | Hello World message |
| `GET /api/hello/{name}` | Personalized hello |
| `GET /api/info` | App + pod info |
| `GET /actuator/health` | Health status |
| `GET /actuator/metrics` | App metrics |
| `GET /actuator/prometheus` | Prometheus metrics |

## Observability

```bash
# Start all port-forwards
kubectl port-forward svc/kiali -n istio-system 20001:20001 --address 0.0.0.0 &
kubectl port-forward svc/grafana -n istio-system 3000:3000 --address 0.0.0.0 &
kubectl port-forward svc/tracing -n istio-system 16686:80 --address 0.0.0.0 &
kubectl port-forward svc/prometheus -n istio-system 9090:9090 --address 0.0.0.0 &
```

| Tool | URL | Purpose |
|---|---|---|
| Kiali | http://localhost:20001 | Service mesh topology |
| Grafana | http://localhost:3000 | Metrics dashboards |
| Jaeger | http://localhost:16686 | Distributed tracing |
| Prometheus | http://localhost:9090 | Raw metrics |

## Key Lessons Learned

### 1. Always Include Actuator
```xml
<dependency>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-actuator</artifactId>
</dependency>
```
Without this `/actuator/health` returns 404 → CrashLoopBackOff!

### 2. Use startupProbe for Spring Boot
```yaml
startupProbe:
  httpGet:
    path: /actuator/health
    port: 8080
  failureThreshold: 30  # 300 seconds to start
  periodSeconds: 10
```

### 3. Disable Istio Probe Rewriting
```yaml
annotations:
  sidecar.istio.io/rewriteAppHTTPProbers: "false"
  proxy.istio.io/config: '{"holdApplicationUntilProxyStarts": true}'
```

### 4. Use Full K8s DNS for Cross-Namespace
```yaml
# WRONG - Docker Compose hostname
value: "redis"

# CORRECT - K8s full DNS
value: "redis.infra.svc.cluster.local"
```

### 5. Use Permissive mTLS for Istio
```yaml
apiVersion: security.istio.io/v1beta1
kind: PeerAuthentication
spec:
  mtls:
    mode: PERMISSIVE
```

### 6. Gateway Must Be in istio-system
```yaml
metadata:
  namespace: istio-system  # NOT apps namespace!
```

### 7. Every Deployment Needs a Service
```bash
# Always verify after deploy!
kubectl get svc -n apps
kubectl get svc -n infra
```

## Helm Commands

```bash
# Install
helm install hello-world ./helm/hello-world

# Upgrade
helm upgrade hello-world ./helm/hello-world

# Install or upgrade (idempotent - use this!)
helm upgrade --install hello-world ./helm/hello-world

# Override values
helm upgrade --install hello-world ./helm/hello-world \
  --set image.tag=2.0.0 \
  --set replicaCount=3

# Uninstall
helm uninstall hello-world

# Check status
helm list
helm status hello-world
```

## Debugging Commands

```bash
# Check pod status
kubectl get pods -n apps
kubectl get pods -n apps -w  # Watch

# Check logs
kubectl logs -n apps -l app=hello-world -c hello-world --tail=50
kubectl logs -n apps -l app=hello-world -c hello-world --previous  # Crashed pod

# Check events (most useful for debugging!)
kubectl describe pod -n apps <pod-name>

# Check DNS resolution
kubectl exec -n apps -it <pod> -c hello-world -- curl http://hello-world.apps.svc.cluster.local:8080/api/health

# Check env vars in pod
kubectl exec -n apps -it <pod> -c hello-world -- env

# Check probes
kubectl describe pod -n apps <pod> | grep -A5 "Startup\|Liveness\|Readiness"

# Check Istio sidecar
kubectl get pods -n apps  # Should show 2/2 (app + istio-proxy)
```

## Cleanup

```bash
helm uninstall hello-world
kind delete cluster --name hello-world
```
