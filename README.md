# Lattice Cloud Deploy — El Séptimo Pilar

> **"Para que Amazon o Google te compren, tienes que demostrar que tu software se despliega solo."**

One-click Infrastructure-as-Code for the full **Lattice Suite** — the enterprise AI Governance platform. Provisions secure, production-grade infrastructure on AWS, Azure, or GCP in under 3 minutes.

---

## What Gets Deployed

| Component                | Description                                                  |
| ------------------------ | ------------------------------------------------------------ |
| **Lattice Proxy**        | Transparent LLM gateway with rate limiting                   |
| **Lattice Cost**         | AI FinOps — budget enforcement + Redis cache + smart routing |
| **Lattice Dashboard**    | Real-time observability UI                                   |
| **Redis**                | Response cache and budget counters                           |
| **PostgreSQL**           | Persistent storage for audit logs                            |
| **Prometheus + Grafana** | Full observability stack                                     |

---

## Quick Start

### 1. Prerequisites

```bash
# Required tools
terraform >= 1.5.0
helm      >= 3.12.0
kubectl   >= 1.28.0

# Cloud CLIs (install the one for your target cloud)
aws       # https://docs.aws.amazon.com/cli/latest/userguide/install-cliv2.html
az        # https://docs.microsoft.com/en-us/cli/azure/install-azure-cli
gcloud    # https://cloud.google.com/sdk/docs/install
```

### 2. Set required secrets

```bash
export LATTICE_REDIS_PASSWORD="your-strong-redis-password"
export LATTICE_OPENAI_API_KEY="sk-..."
```

### 3. Deploy to your cloud

```bash
# AWS
make deploy-aws ENV=prod

# Azure
make deploy-azure ENV=prod

# GCP
make deploy-gcp ENV=prod
```

That's it. The script provisions all infrastructure via Terraform, then deploys the Helm chart.

---

## Local Development

Run the full stack locally with Docker Compose:

```bash
make local-up
```

| Service    | URL                   |
| ---------- | --------------------- |
| Proxy      | http://localhost:8080 |
| Cost API   | http://localhost:8081 |
| Dashboard  | http://localhost:3000 |
| Grafana    | http://localhost:3001 |
| Prometheus | http://localhost:9090 |

```bash
make local-down   # stop and clean up volumes
```

---

## Repository Structure

```
lattice-cloud-deploy/
├── terraform/
│   ├── aws/          # VPC, EKS, RDS (PostgreSQL), ElastiCache (Redis)
│   ├── azure/        # VNet, AKS, PostgreSQL Flexible, Azure Cache for Redis
│   └── gcp/          # VPC, GKE, Cloud SQL, Memorystore
├── kubernetes/
│   └── helm/
│       └── lattice-suite/
│           ├── Chart.yaml
│           ├── values.yaml        # all tunable defaults
│           └── templates/         # Deployments, Services, Ingress, HPA
├── docker/
│   └── docker-compose.yml        # local production stack
├── scripts/
│   ├── deploy.sh                  # one-click cloud deploy
│   └── teardown.sh                # safe destruction with confirmation
└── Makefile                       # shortcut commands
```

---

## Cloud Architecture

### AWS

```
Region (us-east-1)
└── VPC (10.0.0.0/16)
    ├── Private Subnets × 3 AZs
    │   ├── EKS Node Group (t3.medium, 2–10 nodes)
    │   ├── RDS PostgreSQL 15 (Multi-AZ in prod)
    │   └── ElastiCache Redis 7 (replication group)
    └── Public Subnets × 3 AZs
        └── NAT Gateway × 3, Load Balancer
```

### Azure

```
Resource Group: lattice-suite-rg
└── VNet (10.1.0.0/16)
    ├── AKS Subnet → AKS cluster (Standard_D2s_v3, 3 nodes)
    ├── Services Subnet → PostgreSQL Flexible Server v15
    └── Azure Cache for Redis (Standard C1, TLS 1.2)
```

### GCP

```
Project
└── VPC (10.2.0.0/16)
    ├── GKE Subnet (pods: 10.3.0.0/16, services: 10.4.0.0/20)
    │   └── GKE Cluster (e2-standard-2, 1–10 nodes per zone, autoscaling)
    ├── Cloud SQL PostgreSQL 15 (private IP, REGIONAL HA in prod)
    └── Memorystore Redis 7 (STANDARD_HA in prod, TLS)
```

---

## Helm Chart Configuration

Key parameters in `values.yaml`:

```yaml
proxy:
  replicaCount: 2
  autoscaling:
    enabled: true
    maxReplicas: 10

cost:
  env:
    DEFAULT_DAILY_LIMIT_USD: "50.0"
    CACHE_TTL: "1h"
    CHEAP_MODEL: gpt-4o-mini
    POWERFUL_MODEL: gpt-4o

ingress:
  hosts:
    proxy:
      host: proxy.lattice.example.com
```

Override at deploy time:

```bash
helm upgrade --install lattice-suite kubernetes/helm/lattice-suite \
  --set proxy.replicaCount=4 \
  --set cost.env.DEFAULT_DAILY_LIMIT_USD="200.0" \
  --set secrets.redisPassword="$LATTICE_REDIS_PASSWORD" \
  --set secrets.openaiApiKey="$LATTICE_OPENAI_API_KEY"
```

---

## Security

- All secrets managed via Kubernetes `Secret` objects — **never in values.yaml**
- Pods run as non-root (`runAsUser: 1000`) with read-only root filesystem
- All database and Redis connections use TLS/encryption at rest
- VPC flow logs enabled on AWS and GCP
- RDS deletion protection enabled for `prod` environments
- EKS, AKS, and GKE clusters use private node endpoints

---

## Teardown

```bash
make teardown-aws ENV=prod    # prompts for confirmation on prod
make teardown-azure ENV=prod
make teardown-gcp ENV=prod
```

---

## Part of the Lattice Suite

| #     | Pillar                   | Repository                                                                                |
| ----- | ------------------------ | ----------------------------------------------------------------------------------------- |
| 1     | Lattice Proxy            | [Karcsihack/lattice-proxy](https://github.com/Karcsihack/lattice-proxy)                   |
| 2     | Lattice Automate         | [Karcsihack/lattice-automate](https://github.com/Karcsihack/lattice-automate)             |
| 3     | Lattice Dashboard        | [Karcsihack/lattice-dashboard](https://github.com/Karcsihack/lattice-dashboard)           |
| 4     | Lattice SDK              | [Karcsihack/lattice-sdk](https://github.com/Karcsihack/lattice-sdk)                       |
| 5     | Lattice Shield           | [Karcsihack/lattice-shield](https://github.com/Karcsihack/lattice-shield)                 |
| 6     | Lattice Cost             | [Karcsihack/lattice-cost](https://github.com/Karcsihack/lattice-cost)                     |
| **7** | **Lattice Cloud Deploy** | **[Karcsihack/lattice-cloud-deploy](https://github.com/Karcsihack/lattice-cloud-deploy)** |
