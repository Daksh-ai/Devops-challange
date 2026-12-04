#!/usr/bin/env bash
set -euo pipefail

CLUSTER_NAME="demo"
NAMESPACE="demo"
RELEASE="demo"
CHART_DIR="./chart"
BUILD_CONTEXT="./service"
IMAGE_REPO="demo-app"
IMAGE_TAG="latest"
INGRESS_NGINX_VERSION="controller-v1.11.2"
INGRESS_MANIFEST="https://raw.githubusercontent.com/kubernetes/ingress-nginx/${INGRESS_NGINX_VERSION}/deploy/static/provider/kind/deploy.yaml"

log() { printf '\n==> %s\n' "$*"; }

cd "$(dirname "${BASH_SOURCE[0]}")"

for cmd in docker kind kubectl helm; do
  command -v "$cmd" >/dev/null 2>&1 || { echo "Missing required tool: $cmd" >&2; exit 1; }
done

if kind get clusters 2>/dev/null | grep -qx "${CLUSTER_NAME}"; then
  log "kind cluster '${CLUSTER_NAME}' already exists, reusing"
else
  log "Creating kind cluster '${CLUSTER_NAME}'"
  cat <<EOF | kind create cluster --name "${CLUSTER_NAME}" --config=-
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
nodes:
  - role: control-plane
    kubeadmConfigPatches:
      - |
        kind: InitConfiguration
        nodeRegistration:
          kubeletExtraArgs:
            node-labels: "ingress-ready=true"
    extraPortMappings:
      - containerPort: 80
        hostPort: 80
        protocol: TCP
      - containerPort: 443
        hostPort: 443
        protocol: TCP
EOF
fi

kubectl config use-context "kind-${CLUSTER_NAME}" >/dev/null
kubectl label nodes --all ingress-ready=true --overwrite >/dev/null

log "Installing ingress-nginx (${INGRESS_NGINX_VERSION})"
kubectl apply -f "${INGRESS_MANIFEST}"

log "Waiting for ingress-nginx controller to be ready"
kubectl -n ingress-nginx rollout status deployment/ingress-nginx-controller --timeout=180s
kubectl -n ingress-nginx wait --for=condition=complete job/ingress-nginx-admission-create --timeout=120s || true
kubectl -n ingress-nginx wait --for=condition=complete job/ingress-nginx-admission-patch --timeout=120s || true

log "Building image ${IMAGE_REPO}:${IMAGE_TAG}"
docker build -t "${IMAGE_REPO}:${IMAGE_TAG}" "${BUILD_CONTEXT}"

log "Loading image into kind cluster"
kind load docker-image "${IMAGE_REPO}:${IMAGE_TAG}" --name "${CLUSTER_NAME}"

log "Installing Helm release '${RELEASE}' into namespace '${NAMESPACE}'"
helm upgrade --install "${RELEASE}" "${CHART_DIR}" \
  --namespace "${NAMESPACE}" \
  --create-namespace \
  --set image.repository="${IMAGE_REPO}" \
  --set image.tag="${IMAGE_TAG}" \
  --set image.pullPolicy=IfNotPresent \
  --wait --timeout 180s

log "Deployment complete:"
helm status "${RELEASE}" --namespace "${NAMESPACE}" | head -n 8
kubectl -n "${NAMESPACE}" get pods,svc,ingress