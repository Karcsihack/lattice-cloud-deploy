variable "gcp_project_id" {
  description = "GCP Project ID where the Lattice Suite will be deployed"
  type        = string
}

variable "gcp_region" {
  description = "GCP region for deployment"
  type        = string
  default     = "us-central1"
}

variable "gcp_zone" {
  description = "GCP zone for zonal resources"
  type        = string
  default     = "us-central1-a"
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "prod"
}

variable "project_name" {
  description = "Name prefix for all resources"
  type        = string
  default     = "lattice"
}

variable "vpc_cidr" {
  description = "Primary IP range for the VPC"
  type        = string
  default     = "10.2.0.0/16"
}

variable "gke_node_count" {
  description = "Number of nodes per zone in GKE node pool"
  type        = number
  default     = 1
}

variable "gke_machine_type" {
  description = "Machine type for GKE nodes"
  type        = string
  default     = "e2-standard-2"
}

variable "gke_kubernetes_version" {
  description = "Kubernetes version for GKE cluster"
  type        = string
  default     = "1.28"
}

variable "labels" {
  description = "Labels to apply to GCP resources"
  type        = map(string)
  default = {
    project    = "lattice-suite"
    managed_by = "terraform"
  }
}
