# ──────────────────────────────────────────────────────────────
# Lattice Suite Cloud Deploy — Makefile
# ──────────────────────────────────────────────────────────────

.PHONY: help deploy-aws deploy-azure deploy-gcp local-up local-down \
        tf-plan-aws tf-plan-azure tf-plan-gcp helm-lint helm-template \
        teardown-aws teardown-azure teardown-gcp

CLOUD    ?= aws
ENV      ?= prod
TF_DIR    = terraform/$(CLOUD)
HELM_DIR  = kubernetes/helm/lattice-suite

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-22s\033[0m %s\n", $$1, $$2}' | sort

# ── Local Development ─────────────────────────────────────────
local-up: ## Start full Lattice Suite locally (Docker Compose)
	docker compose -f docker/docker-compose.yml up -d
	@echo "Lattice Suite is up:"
	@echo "  Proxy     → http://localhost:8080"
	@echo "  Cost      → http://localhost:8081"
	@echo "  Dashboard → http://localhost:3000"
	@echo "  Grafana   → http://localhost:3001  (admin / lattice_grafana_secret)"
	@echo "  Prometheus→ http://localhost:9090"

local-down: ## Stop local Lattice Suite
	docker compose -f docker/docker-compose.yml down -v

# ── Terraform Plans ───────────────────────────────────────────
tf-plan-aws: ## Preview AWS infrastructure changes
	@cd terraform/aws && terraform init -upgrade && terraform plan -var="environment=$(ENV)"

tf-plan-azure: ## Preview Azure infrastructure changes
	@cd terraform/azure && terraform init -upgrade && terraform plan -var="environment=$(ENV)"

tf-plan-gcp: ## Preview GCP infrastructure changes
	@cd terraform/gcp && terraform init -upgrade && terraform plan -var="environment=$(ENV)"

# ── Cloud Deployments ─────────────────────────────────────────
deploy-aws: ## Deploy Lattice Suite to AWS EKS (ENV=prod)
	@bash scripts/deploy.sh aws $(ENV)

deploy-azure: ## Deploy Lattice Suite to Azure AKS (ENV=prod)
	@bash scripts/deploy.sh azure $(ENV)

deploy-gcp: ## Deploy Lattice Suite to GCP GKE (ENV=prod)
	@bash scripts/deploy.sh gcp $(ENV)

# ── Teardowns ─────────────────────────────────────────────────
teardown-aws: ## Destroy all AWS resources (dangerous!)
	@bash scripts/teardown.sh aws $(ENV)

teardown-azure: ## Destroy all Azure resources (dangerous!)
	@bash scripts/teardown.sh azure $(ENV)

teardown-gcp: ## Destroy all GCP resources (dangerous!)
	@bash scripts/teardown.sh gcp $(ENV)

# ── Helm ──────────────────────────────────────────────────────
helm-lint: ## Lint the Helm chart
	helm lint $(HELM_DIR) \
		--set secrets.redisPassword=lint-placeholder \
		--set secrets.openaiApiKey=lint-placeholder

helm-template: ## Render Helm templates (dry-run)
	helm template lattice-suite $(HELM_DIR) \
		--set secrets.redisPassword=lint-placeholder \
		--set secrets.openaiApiKey=lint-placeholder

helm-deps: ## Update Helm chart dependencies
	helm dependency update $(HELM_DIR)
