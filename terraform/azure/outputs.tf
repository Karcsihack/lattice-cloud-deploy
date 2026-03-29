output "resource_group_name" {
  description = "Name of the Azure Resource Group"
  value       = azurerm_resource_group.lattice.name
}

output "aks_cluster_name" {
  description = "Name of the AKS cluster"
  value       = azurerm_kubernetes_cluster.lattice.name
}

output "aks_cluster_fqdn" {
  description = "FQDN for the AKS cluster"
  value       = azurerm_kubernetes_cluster.lattice.fqdn
}

output "postgres_fqdn" {
  description = "FQDN for PostgreSQL flexible server"
  value       = azurerm_postgresql_flexible_server.lattice.fqdn
  sensitive   = true
}

output "redis_hostname" {
  description = "Hostname for Azure Cache for Redis"
  value       = azurerm_redis_cache.lattice.hostname
  sensitive   = true
}

output "redis_primary_access_key" {
  description = "Primary access key for Redis"
  value       = azurerm_redis_cache.lattice.primary_access_key
  sensitive   = true
}

output "kubeconfig_command" {
  description = "Azure CLI command to get AKS credentials"
  value       = "az aks get-credentials --resource-group ${azurerm_resource_group.lattice.name} --name ${azurerm_kubernetes_cluster.lattice.name}"
}
