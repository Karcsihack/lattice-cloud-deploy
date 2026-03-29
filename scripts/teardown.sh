#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────
# lattice-cloud-deploy/scripts/teardown.sh
# Safely destroy all Lattice Suite resources from the cloud.
# Usage: ./scripts/teardown.sh [aws|azure|gcp] [environment]
# ──────────────────────────────────────────────────────────────
set -euo pipefail

CLOUD="${1:-aws}"
ENV="${2:-prod}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
TF_DIR="$ROOT_DIR/terraform/$CLOUD"

RED='\033[0;31m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

log()  { echo -e "${CYAN}[lattice-teardown]${NC} $*"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $*"; }
die()  { echo -e "${RED}[ERROR]${NC} $*" >&2; exit 1; }

[[ "$CLOUD" =~ ^(aws|azure|gcp)$ ]] || die "Cloud must be aws, azure, or gcp"

if [[ "$ENV" == "prod" ]]; then
  warn "You are about to destroy PRODUCTION infrastructure on $CLOUD."
  read -r -p "Type 'destroy-prod' to confirm: " confirm
  [[ "$confirm" == "destroy-prod" ]] || die "Teardown cancelled."
fi

# ── Step 1: Uninstall Helm release ────────────────────────────
log "Step 1/2 — Uninstalling Helm release..."
if helm status lattice-suite -n lattice-suite >/dev/null 2>&1; then
  helm uninstall lattice-suite -n lattice-suite --wait
  kubectl delete namespace lattice-suite --ignore-not-found
  log "Helm release removed."
else
  warn "Helm release not found, skipping."
fi

# ── Step 2: Terraform destroy ─────────────────────────────────
log "Step 2/2 — Destroying infrastructure on $CLOUD..."
cd "$TF_DIR"
terraform init -upgrade
terraform destroy -var="environment=$ENV" -auto-approve
log "Infrastructure destroyed on $CLOUD."
