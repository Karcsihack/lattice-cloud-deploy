#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────
# lattice-cloud-deploy/scripts/deploy.sh
# One-click deploy of the full Lattice Suite to AWS/Azure/GCP
# Usage: ./scripts/deploy.sh [aws|azure|gcp] [environment]
# ──────────────────────────────────────────────────────────────
set -euo pipefail

CLOUD="${1:-aws}"
ENV="${2:-prod}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
TF_DIR="$ROOT_DIR/terraform/$CLOUD"
HELM_DIR="$ROOT_DIR/kubernetes/helm/lattice-suite"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

log()  { echo -e "${CYAN}[lattice-deploy]${NC} $*"; }
ok()   { echo -e "${GREEN}[OK]${NC} $*"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $*"; }
die()  { echo -e "${RED}[ERROR]${NC} $*" >&2; exit 1; }

# ── Validation ────────────────────────────────────────────────
[[ "$CLOUD" =~ ^(aws|azure|gcp)$ ]] || die "Cloud must be aws, azure, or gcp"
[[ "$ENV"   =~ ^(dev|staging|prod)$ ]] || die "Environment must be dev, staging, or prod"

command -v terraform >/dev/null 2>&1 || die "terraform not found. Install from https://developer.hashicorp.com/terraform/install"
command -v helm      >/dev/null 2>&1 || die "helm not found. Install from https://helm.sh/docs/intro/install"
command -v kubectl   >/dev/null 2>&1 || die "kubectl not found."

# ── Cloud-specific pre-flight ─────────────────────────────────
case "$CLOUD" in
  aws)
    command -v aws >/dev/null 2>&1 || die "aws CLI not found."
    aws sts get-caller-identity >/dev/null || die "AWS credentials not configured."
    ;;
  azure)
    command -v az >/dev/null 2>&1 || die "azure CLI not found."
    az account show >/dev/null || die "Azure credentials not configured. Run: az login"
    ;;
  gcp)
    command -v gcloud >/dev/null 2>&1 || die "gcloud CLI not found."
    gcloud auth list --filter=status:ACTIVE --format="value(account)" | grep -q . || die "GCP credentials not configured. Run: gcloud auth login"
    ;;
esac

# ── Check required secrets ────────────────────────────────────
: "${LATTICE_REDIS_PASSWORD:?Required: export LATTICE_REDIS_PASSWORD=...}"
: "${LATTICE_OPENAI_API_KEY:?Required: export LATTICE_OPENAI_API_KEY=...}"

# ── Step 1: Terraform ─────────────────────────────────────────
log "Step 1/4 — Provisioning infrastructure on $CLOUD (env: $ENV)..."
cd "$TF_DIR"
terraform init -upgrade
terraform plan -var="environment=$ENV" -out=tfplan
terraform apply -auto-approve tfplan
ok "Infrastructure provisioned."

# ── Step 2: Kubeconfig ────────────────────────────────────────
log "Step 2/4 — Configuring kubectl..."
case "$CLOUD" in
  aws)
    CLUSTER_NAME=$(terraform output -raw eks_cluster_name)
    REGION=$(terraform output -raw aws_region 2>/dev/null || echo "us-east-1")
    aws eks update-kubeconfig --region "$REGION" --name "$CLUSTER_NAME"
    ;;
  azure)
    RG=$(terraform output -raw resource_group_name)
    AKS=$(terraform output -raw aks_cluster_name)
    az aks get-credentials --resource-group "$RG" --name "$AKS" --overwrite-existing
    ;;
  gcp)
    eval "$(terraform output -raw kubeconfig_command)"
    ;;
esac
ok "kubectl configured."

# ── Step 3: Helm dependencies ────────────────────────────────
log "Step 3/4 — Updating Helm dependencies..."
cd "$HELM_DIR"
helm dependency update
ok "Helm dependencies ready."

# ── Step 4: Deploy Lattice Suite ─────────────────────────────
log "Step 4/4 — Deploying Lattice Suite via Helm..."
helm upgrade --install lattice-suite "$HELM_DIR" \
  --namespace lattice-suite \
  --create-namespace \
  --set global.environment="$ENV" \
  --set secrets.redisPassword="$LATTICE_REDIS_PASSWORD" \
  --set secrets.openaiApiKey="$LATTICE_OPENAI_API_KEY" \
  --wait \
  --timeout 10m

ok "Lattice Suite deployed successfully!"
echo ""
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}  Lattice Suite is live on $CLOUD ($ENV)${NC}"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
kubectl get ingress -n lattice-suite
