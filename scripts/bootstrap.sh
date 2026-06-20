#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "=== ArgoCD GitOps Bootstrap ==="
echo ""

# Check prerequisites
for cmd in kubectl kind; do
  if ! command -v "$cmd" &> /dev/null; then
    echo "ERROR: $cmd is required but not installed."
    exit 1
  fi
done

# Check if cluster already exists
if kind get clusters 2>/dev/null | grep -q "^argocd-demo$"; then
  echo "Kind cluster 'argocd-demo' already exists."
  echo "Delete it first with: kind delete cluster --name argocd-demo"
  exit 1
fi

# Create Kind cluster
echo "Creating Kind cluster..."
kind create cluster \
  --name argocd-demo \
  --wait 60s \
  --config "$SCRIPT_DIR/kind-config.yaml"

echo ""

# Install ArgoCD
echo "Installing ArgoCD..."
kubectl apply -k "$ROOT_DIR/bootstrap/clusters/local/argo-cd"

echo ""
echo "Waiting for ArgoCD pods to be ready..."
kubectl wait --namespace argocd \
  --for=condition=ready pod \
  --selector=app.kubernetes.io/name=argocd-server \
  --timeout=120s

kubectl wait --namespace argocd \
  --for=condition=ready pod \
  --selector=app.kubernetes.io/name=argocd-application-controller \
  --timeout=120s

kubectl wait --namespace argocd \
  --for=condition=ready pod \
  --selector=app.kubernetes.io/name=argocd-repo-server \
  --timeout=120s

# Wait for CRDs
echo "Waiting for ArgoCD CRDs..."
kubectl wait --namespace argocd \
  --for condition=established \
  --timeout=60s \
  crd/applications.argoproj.io

kubectl wait --namespace argocd \
  --for condition=established \
  --timeout=60s \
  crd/applicationsets.argoproj.io

# Apply root app
echo ""
echo "Applying ArgoCD root application..."
kubectl apply -f "$ROOT_DIR/bootstrap/clusters/local/argo-cd.yaml"
kubectl apply -f "$ROOT_DIR/bootstrap/clusters/local/root.yaml"

# Print credentials
echo ""
echo "============================================"
echo "  ArgoCD is ready!"
echo "============================================"
echo ""
echo "  Username: admin"
echo "  Password: $(kubectl get secret argocd-initial-admin-secret -n argocd -o jsonpath='{.data.password}' | base64 -d)"
echo ""
echo "  To access the ArgoCD UI:"
echo "    kubectl port-forward -n argocd svc/argocd-server 8080:443"
echo "    Open: https://localhost:8080"
echo ""
echo "  Next step: build and load app images:"
echo "    ./scripts/build-images.sh"
echo ""
