#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
CLUSTER_NAME="argocd-demo"

echo "=== Building Docker Images ==="
echo ""

# Resolve source directories (sibling repos by default)
DS_AGENTS_DIR="${DS_AGENTS_DIR:-$(cd "$ROOT_DIR/../ds-agents" 2>/dev/null && pwd)}"
PORTFOLIO_DIR="${PORTFOLIO_DIR:-$(cd "$ROOT_DIR/../portfolio/hrushi.dev" 2>/dev/null && pwd)}"

# Build ds-agents
if [ -d "$DS_AGENTS_DIR" ]; then
  echo "Building ds-agents from: $DS_AGENTS_DIR"
  docker build -t ds-agents:latest -f "$ROOT_DIR/dockerfiles/ds-agents/Dockerfile" "$DS_AGENTS_DIR"
  echo "Loading ds-agents into Kind..."
  kind load docker-image ds-agents:latest --name "$CLUSTER_NAME"
  echo "  ds-agents loaded."
else
  echo "SKIP: ds-agents source not found at $DS_AGENTS_DIR"
  echo "  Set DS_AGENTS_DIR env var to the correct path."
fi

echo ""

# Build portfolio
if [ -d "$PORTFOLIO_DIR" ]; then
  echo "Building portfolio from: $PORTFOLIO_DIR"
  docker build -t portfolio:latest -f "$ROOT_DIR/dockerfiles/portfolio/Dockerfile" "$PORTFOLIO_DIR"
  echo "Loading portfolio into Kind..."
  kind load docker-image portfolio:latest --name "$CLUSTER_NAME"
  echo "  portfolio loaded."
else
  echo "SKIP: portfolio source not found at $PORTFOLIO_DIR"
  echo "  Set PORTFOLIO_DIR env var to the correct path."
fi

echo ""
echo "Done! ArgoCD will auto-sync the deployments."
echo ""
echo "Access the apps:"
echo "  Portfolio:  http://localhost:3000"
echo "  DS-Agents:  http://localhost:8501"
echo ""
