terraform {
  required_version = ">= 1.5.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.80"
    }
  }

  backend "azurerm" {
    resource_group_name  = "lattice-tfstate-rg"
    storage_account_name = "latticetfstate"
    container_name       = "tfstate"
    key                  = "azure/terraform.tfstate"
  }
}

provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }
}

# ──────────────────────────────────────────────────────────────
# Resource Group
# ──────────────────────────────────────────────────────────────
resource "azurerm_resource_group" "lattice" {
  name     = var.resource_group_name
  location = var.azure_location
  tags     = merge(var.tags, { Environment = var.environment })
}

# ──────────────────────────────────────────────────────────────
# Virtual Network
# ──────────────────────────────────────────────────────────────
resource "azurerm_virtual_network" "lattice" {
  name                = "${var.project_name}-${var.environment}-vnet"
  address_space       = var.vnet_address_space
  location            = azurerm_resource_group.lattice.location
  resource_group_name = azurerm_resource_group.lattice.name
  tags                = merge(var.tags, { Environment = var.environment })
}

resource "azurerm_subnet" "aks_nodes" {
  name                 = "${var.project_name}-aks-nodes"
  resource_group_name  = azurerm_resource_group.lattice.name
  virtual_network_name = azurerm_virtual_network.lattice.name
  address_prefixes     = ["10.1.1.0/24"]
}

resource "azurerm_subnet" "services" {
  name                 = "${var.project_name}-services"
  resource_group_name  = azurerm_resource_group.lattice.name
  virtual_network_name = azurerm_virtual_network.lattice.name
  address_prefixes     = ["10.1.2.0/24"]

  delegation {
    name = "fs"
    service_delegation {
      name = "Microsoft.DBforPostgreSQL/flexibleServers"
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }
}

# ──────────────────────────────────────────────────────────────
# AKS Cluster
# ──────────────────────────────────────────────────────────────
resource "azurerm_kubernetes_cluster" "lattice" {
  name                = "${var.project_name}-${var.environment}-aks"
  location            = azurerm_resource_group.lattice.location
  resource_group_name = azurerm_resource_group.lattice.name
  dns_prefix          = "${var.project_name}-${var.environment}"
  kubernetes_version  = var.aks_kubernetes_version

  default_node_pool {
    name            = "general"
    node_count      = var.aks_node_count
    vm_size         = var.aks_node_vm_size
    vnet_subnet_id  = azurerm_subnet.aks_nodes.id
    os_disk_size_gb = 50
  }

  identity {
    type = "SystemAssigned"
  }

  network_profile {
    network_plugin = "azure"
    service_cidr   = "10.2.0.0/16"
    dns_service_ip = "10.2.0.10"
  }

  monitor_metrics {}

  tags = merge(var.tags, { Environment = var.environment })
}

# ──────────────────────────────────────────────────────────────
# PostgreSQL Flexible Server
# ──────────────────────────────────────────────────────────────
resource "azurerm_private_dns_zone" "postgres" {
  name                = "${var.project_name}.postgres.database.azure.com"
  resource_group_name = azurerm_resource_group.lattice.name
}

resource "azurerm_private_dns_zone_virtual_network_link" "postgres" {
  name                  = "${var.project_name}-postgres-vnet-link"
  private_dns_zone_name = azurerm_private_dns_zone.postgres.name
  virtual_network_id    = azurerm_virtual_network.lattice.id
  resource_group_name   = azurerm_resource_group.lattice.name
}

resource "azurerm_postgresql_flexible_server" "lattice" {
  name                   = "${var.project_name}-${var.environment}-postgres"
  resource_group_name    = azurerm_resource_group.lattice.name
  location               = azurerm_resource_group.lattice.location
  version                = "15"
  delegated_subnet_id    = azurerm_subnet.services.id
  private_dns_zone_id    = azurerm_private_dns_zone.postgres.id
  administrator_login    = "lattice_admin"
  administrator_password = random_password.postgres.result
  zone                   = "1"

  storage_mb = 32768
  sku_name   = "GP_Standard_D2s_v3"

  backup_retention_days        = 7
  geo_redundant_backup_enabled = var.environment == "prod"

  depends_on = [azurerm_private_dns_zone_virtual_network_link.postgres]
}

resource "random_password" "postgres" {
  length           = 24
  special          = true
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

resource "azurerm_postgresql_flexible_server_database" "lattice" {
  name      = "lattice"
  server_id = azurerm_postgresql_flexible_server.lattice.id
  collation = "en_US.utf8"
  charset   = "utf8"
}

# ──────────────────────────────────────────────────────────────
# Azure Cache for Redis
# ──────────────────────────────────────────────────────────────
resource "azurerm_redis_cache" "lattice" {
  name                = "${var.project_name}-${var.environment}-redis"
  location            = azurerm_resource_group.lattice.location
  resource_group_name = azurerm_resource_group.lattice.name
  capacity            = 1
  family              = "C"
  sku_name            = "Standard"
  enable_non_ssl_port = false
  minimum_tls_version = "1.2"

  redis_configuration {
    enable_authentication = true
  }

  tags = merge(var.tags, { Environment = var.environment })
}
