###############################################################################
# terraform-scaleway-aisia — outputs (contrat normalisé substrat Kapsule).
# Utiliser cluster_endpoint + kubeconfig pour configurer les providers
# kubernetes/helm dans le root module, puis appeler terraform-aisia-cluster.
###############################################################################

output "cluster_id" {
  description = "ID du cluster Kapsule."
  value       = scaleway_k8s_cluster.aisia.id
}

output "cluster_name" {
  description = "Nom du cluster Kapsule."
  value       = scaleway_k8s_cluster.aisia.name
}

output "cluster_endpoint" {
  description = "Endpoint (apiserver_url) du control plane Kapsule."
  value       = scaleway_k8s_cluster.aisia.apiserver_url
  sensitive   = true
}

output "kubeconfig" {
  description = "Kubeconfig complet du cluster Kapsule (sensible — stocker dans un secret)."
  value       = scaleway_k8s_cluster.aisia.kubeconfig[0].config_file
  sensitive   = true
}

output "cluster_token" {
  description = "Token d'authentification Kapsule (sensible)."
  value       = scaleway_k8s_cluster.aisia.kubeconfig[0].token
  sensitive   = true
}

output "cluster_ca_certificate" {
  description = "CA certificate Kapsule (base64)."
  value       = scaleway_k8s_cluster.aisia.kubeconfig[0].cluster_ca_certificate
  sensitive   = true
}

output "region" {
  description = "Région Scaleway du déploiement."
  value       = var.region
}

output "node_count" {
  description = "Taille du pool de nœuds principal."
  value       = scaleway_k8s_pool.primary.size
}

output "gpu_pool_enabled" {
  description = "Un pool GPU a-t-il été provisionné ?"
  value       = var.gpu_enabled
}

###############################################################################
# GPU — profil matériel, liens de prix officiels (aucun montant dans ce module)
###############################################################################
output "aisia_hardware_profile" {
  description = "Profil matériel AISIA du pool principal (ex. h100-x8), vide sans pool GPU. Valeur de AISIA_HARDWARE_PROFILE."
  value       = local.aisia_hardware_profile
}

output "aisia_env" {
  description = "Variables d'environnement à passer à la stack AISIA (extra_env de terraform-aisia-cluster / terraform-aisia-swarm) : AISIA_HARDWARE_PROFILE. Vide sans pool GPU."
  value       = local.aisia_hardware_profile != "" ? { AISIA_HARDWARE_PROFILE = local.aisia_hardware_profile } : {}
}

output "gpu_pools" {
  description = "Pools GPU déclarés : profil, type d'instance fournisseur, GPUs par nœud, VRAM par GPU, nombre de nœuds et liens (documentation, prix officiel)."
  value = {
    for n, p in local.gpu_pools : n => {
      profile       = p.profile
      instance_type = p.instance_type
      gpu_count     = p.gpu_count
      vendor        = p.vendor
      vram_gb       = try(p.spec.vram_gb, null)
      node_count    = p.node_count
      doc_url       = try(p.spec.doc_url, null)
      pricing_url   = try(p.spec.pricing_url, null)
    }
  }
}

output "gpu_pricing_urls" {
  description = "Page de prix officielle du fournisseur par pool GPU. Aucun prix n'est stocké dans ce module : le tarif dépend de la région, du contrat et du moment."
  value       = { for n, p in local.gpu_pools : n => try(p.spec.pricing_url, null) }
}

output "gpu_model_store_path" {
  description = "Chemin des modèles sur les nœuds GPU (disque local, jamais NFS)."
  value       = "/var/lib/aisia/models"
}
