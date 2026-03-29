output "gke_cluster_name" {
  description = "Name of the GKE cluster"
  value       = google_container_cluster.lattice.name
}

output "gke_cluster_endpoint" {
  description = "Endpoint for the GKE cluster"
  value       = google_container_cluster.lattice.endpoint
  sensitive   = true
}

output "sql_connection_name" {
  description = "Connection name for Cloud SQL (for Cloud SQL Proxy)"
  value       = google_sql_database_instance.lattice.connection_name
  sensitive   = true
}

output "sql_private_ip" {
  description = "Private IP address of Cloud SQL instance"
  value       = google_sql_database_instance.lattice.private_ip_address
  sensitive   = true
}

output "redis_host" {
  description = "Host address for Memorystore Redis"
  value       = google_redis_instance.lattice.host
  sensitive   = true
}

output "redis_port" {
  description = "Port for Memorystore Redis"
  value       = google_redis_instance.lattice.port
}

output "kubeconfig_command" {
  description = "gcloud command to get GKE credentials"
  value       = "gcloud container clusters get-credentials ${google_container_cluster.lattice.name} --region ${var.gcp_region} --project ${var.gcp_project_id}"
}
