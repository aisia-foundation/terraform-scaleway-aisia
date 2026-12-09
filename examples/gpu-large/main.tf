###############################################################################
# Exemple GPU « large » — terraform-scaleway-aisia (substrat Kapsule)
#
# Prérequis : credentials Scaleway via env vars.
#   export SCW_ACCESS_KEY=...
#   export SCW_SECRET_KEY=...
#   export SCW_DEFAULT_ORGANIZATION_ID=...
#   export SCW_DEFAULT_PROJECT_ID=...
###############################################################################

terraform {
  required_version = ">= 1.5"

  required_providers {
    scaleway = {
      source  = "scaleway/scaleway"
      version = "~> 2.76"
    }
  }
}

provider "scaleway" {
  region = "fr-par"
  zone   = "fr-par-1"
  # access_key      = "..."  # ou SCW_ACCESS_KEY
  # secret_key      = "..."  # ou SCW_SECRET_KEY
  # organization_id = "..."  # ou SCW_DEFAULT_ORGANIZATION_ID
  # project_id      = "..."  # ou SCW_DEFAULT_PROJECT_ID
}

###############################################################################
# L1 — substrat Kapsule (1 nœud DEV1-M, profil S)
###############################################################################
module "aisia_scaleway_k8s" {
  # Registre HCP privé (nécessite credentials) :
  #   source  = "aisia-foundation/aisia/scaleway"
  #   version = "6.14.50"
  source = "../../"

  org_id      = "acme"
  service_key = "C1"
  image_tag   = "v6.14.50"
  tier        = "saas"

  region       = "fr-par"
  cluster_name = "aisia-acme"
  node_count   = 1
  node_type    = "DEV1-M"
  k8s_version  = "1.30"
  cni          = "cilium"
  # GPU optionnel (AISIA v6.14.50) : 8× H100 SXM (H100-SXM-8-80G).
  # gpu_pools = {} (défaut) ne crée aucun GPU.
  gpu_pools = {
    local-models = {
      gpu_class     = "h100"
      gpu_count     = 8
      node_count    = 1
      min_nodes     = 0 # mise à l'échelle à zéro quand aucun pod GPU n'est demandé
      max_nodes     = 2
      model_disk_gb = 4000 # 8 GPU : modèles de plusieurs centaines de Go
    }
  }
}

###############################################################################
# L2 — déploiement AISIA (dans votre root module après cet example) :
#
# provider "kubernetes" {
#   host  = module.aisia_scaleway_k8s.cluster_endpoint
#   token = module.aisia_scaleway_k8s.cluster_token
#   cluster_ca_certificate = base64decode(module.aisia_scaleway_k8s.cluster_ca_certificate)
# }
#
# module "aisia_app" {
#   source  = "aisia-foundation/cluster/aisia"
#   version = "6.14.50"
#   image_tag = "v6.14.50"
#   tier      = "saas"
#   domain    = "acme.aisia.fr"
# }
###############################################################################

output "cluster_id" {
  value = module.aisia_scaleway_k8s.cluster_id
}

output "cluster_name" {
  value = module.aisia_scaleway_k8s.cluster_name
}

###############################################################################
# L2 GPU (dans votre root module après cet exemple) : profil matériel et
# placement Ollama/vLLM. `aisia_env` transmet AISIA_HARDWARE_PROFILE par extra_env ;
# OLLAMA_CLOUD_HOST, VLLM_CLOUD_URL et VLLM_CLOUD_MODEL sont posés par le module
# d'application (sorties ollama_cloud_url / vllm_cloud_url) quand l'image est renseignée.
#
# module "aisia_app" {
#   source    = "aisia-foundation/cluster/aisia"
#   extra_env = module.aisia_scaleway_k8s.aisia_env
#   ollama_cloud_image = "<image Ollama officielle, tag épinglé>"
#   vllm_cloud_image   = "<image vLLM officielle, tag épinglé>"
#   vllm_cloud_model   = "<modèle à poids ouverts>"
#   gpu_count_per_pod  = 8
#   node_selector_ollama_cloud = { "aisia.fr/ollama-cloud" = "yes" }
#   node_selector_vllm         = { "aisia.fr/vllm" = "yes" }
# }
###############################################################################

output "aisia_env" {
  description = "À passer à la stack AISIA via extra_env : AISIA_HARDWARE_PROFILE."
  value       = module.aisia_scaleway_k8s.aisia_env
}

output "gpu_pricing_urls" {
  description = "Pages de prix officielles du fournisseur (aucun montant dans le module)."
  value       = module.aisia_scaleway_k8s.gpu_pricing_urls
}
