###############################################################################
# terraform-scaleway-aisia — variables d'entrée.
# Substrat Kubernetes Scaleway Kapsule. Contrat normalisé v6.9.61.
#
# Auth Scaleway : le consumer configure `provider "scaleway" { ... }` dans son
# root module avec access_key, secret_key, organization_id, project_id (ou
# SCW_* env vars). Ces credentials ne transitent pas par les variables du module.
###############################################################################

# ── Contrat normalisé (commun à tous les clouds × substrats) ───────────────
variable "org_id" {
  description = "Identifiant de l'organisation AISIA (tenant)."
  type        = string
}

variable "service_key" {
  description = "Brique déployée (C1..C11)."
  type        = string
}

variable "runtime_kind" {
  description = "edge | compute | compute-gpu | data | ops | security."
  type        = string
  default     = "compute"
}

variable "substrate" {
  description = "Substrat cible. Ce module provisionne le substrat 'k8s' (Kapsule)."
  type        = string
  default     = "k8s"
}

variable "profile" {
  description = "Profil de dimensionnement (S | M | L | XL)."
  type        = string
  default     = "S"
}

variable "node_count" {
  description = "Nombre de nœuds du pool Kapsule principal."
  type        = number
  default     = 1

  validation {
    condition     = var.node_count >= 0 && floor(var.node_count) == var.node_count
    error_message = "node_count doit être un entier positif ou nul."
  }
}

variable "image_registry" {
  description = "Registry des images AISIA (utilisé pour les tags Kapsule ; app via terraform-aisia-cluster)."
  type        = string
  default     = "registry.aisia.fr"
}

variable "image_tag" {
  description = "Tag d'image AISIA à déployer (ex. v6.14.54)."
  type        = string
  default     = "v6.14.54"
}

variable "domain" {
  description = "Domaine custom de l'org (vide = *.aisia.fr)."
  type        = string
  default     = ""
}

variable "tier" {
  description = "Offre tarifaire AISIA (saas | baas | paas)."
  type        = string
  default     = "saas"
  validation {
    condition     = contains(["saas", "baas", "paas"], var.tier)
    error_message = "tier doit etre 'saas', 'baas' ou 'paas'."
  }
}

variable "gpu_enabled" {
  description = "Provisionner un pool GPU Kapsule (type gpu_node_type par défaut)."
  type        = bool
  default     = false
}

# ── Spécifiques Scaleway Kapsule ──────────────────────────────────────────
variable "region" {
  description = "Région Scaleway Kapsule (fr-par par défaut pour conformité RGPD)."
  type        = string
  default     = "fr-par"
}

variable "cluster_name" {
  description = "Nom logique du cluster Kapsule (préfixe des ressources)."
  type        = string
  default     = "aisia-scaleway-k8s"
}

variable "node_type" {
  description = "Type d'Instance des nœuds du pool principal (DEV1-M = 3 vCPU / 4 GB ; prod : PRO2-S)."
  type        = string
  default     = "DEV1-M"
}

variable "k8s_version" {
  description = "Version Kubernetes Kapsule (ex : 1.30)."
  type        = string
  default     = "1.30"
}

variable "cni" {
  description = "CNI du cluster Kapsule (cilium | calico | flannel | kilo)."
  type        = string
  default     = "cilium"
}

variable "gpu_node_type" {
  description = "Type d'Instance GPU du pool optionnel (L4-1-24G, RENDER-S, ...)."
  type        = string
  default     = "L4-1-24G"
}

###############################################################################
# GPU — pools de nœuds pour les modèles à poids ouverts (v6.14.50)
###############################################################################
# Pools de nœuds GPU dédiés aux modèles à poids ouverts (AISIA v6.14.50).
# Map « nom du pool => définition » ; vide par défaut = aucun GPU, aucun coût.
# Nom du pool : minuscules/chiffres/tirets, 12 caractères maximum, commence par une lettre.
#
# Champs :
# gpu_class     Classe de GPU : l4, a10g, l40s, a100-40g, a100-80g, h100, h200, mi300x.
# gpu_count     GPUs par nœud : 1, 2, 4 ou 8 (selon le catalogue du fournisseur ;
#               une combinaison absente est refusée au plan, avec la liste des profils offerts).
#     node_count    Nombre de nœuds au démarrage (défaut 1).
#     min_nodes     Borne basse de l'autoscaling (défaut 0 = mise à l'échelle à zéro). (Kapsule : autoscaler intégré.)
#     max_nodes     Borne haute de l'autoscaling (défaut = max(node_count, 1)).
#     model_disk_gb Taille (GiB) du disque LOCAL des modèles, monté sur /var/lib/aisia/models
#                   (disque bloc rattaché au nœud, jamais NFS/NAS ; défaut 500).
#
# Le profil matériel résultant est « <gpu_class>-x<gpu_count> » (ex. h100-x8) : c'est la valeur
# exportée dans AISIA_HARDWARE_PROFILE (sortie aisia_env).
# Scaleway : A10G, A100, H200 et MI300X absents. Le GPU Operator est installé par Scaleway ; labels et taints exigent le provider scaleway >= 2.76.
variable "gpu_pools" {
  description = "Pools de nœuds GPU optionnels pour exécuter localement les modèles à poids ouverts : map nom du pool vers définition (gpu_class, gpu_count, node_count, disque des modèles…). Vide = aucun GPU, aucun coût. Le profil <classe>-x<n> est exporté dans AISIA_HARDWARE_PROFILE."
  type = map(object({
    gpu_class     = string
    gpu_count     = optional(number, 1)
    node_count    = optional(number, 1)
    min_nodes     = optional(number, 0)
    max_nodes     = optional(number)
    model_disk_gb = optional(number, 500)
  }))
  default  = {}
  nullable = false

  validation {
    condition     = alltrue([for k, _ in var.gpu_pools : can(regex("^[a-z][a-z0-9-]{0,11}$", k))])
    error_message = "gpu_pools : nom de pool en minuscules/chiffres/tirets, 12 caractères maximum, commençant par une lettre."
  }

  validation {
    condition     = alltrue([for p in values(var.gpu_pools) : contains(["l4", "a10g", "l40s", "a100-40g", "a100-80g", "h100", "h200", "mi300x"], p.gpu_class)])
    error_message = "gpu_pools[*].gpu_class doit valoir : l4, a10g, l40s, a100-40g, a100-80g, h100, h200, mi300x."
  }

  validation {
    condition     = alltrue([for p in values(var.gpu_pools) : contains([1, 2, 4, 8], p.gpu_count)])
    error_message = "gpu_pools[*].gpu_count doit valoir 1, 2, 4 ou 8."
  }

  validation {
    condition     = alltrue([for p in values(var.gpu_pools) : p.node_count >= 0 && floor(p.node_count) == p.node_count && p.model_disk_gb >= 100 && floor(p.model_disk_gb) == p.model_disk_gb])
    error_message = "gpu_pools[*] : node_count et model_disk_gb doivent être des entiers, respectivement >= 0 et >= 100."
  }

  validation {
    condition = alltrue([
      for p in values(var.gpu_pools) :
      p.min_nodes >= 0 && floor(p.min_nodes) == p.min_nodes &&
      (p.max_nodes == null ? true : floor(p.max_nodes) == p.max_nodes) &&
      p.min_nodes <= p.node_count && p.node_count <= coalesce(p.max_nodes, max(p.node_count, 1))
    ])
    error_message = "gpu_pools[*] : les bornes doivent être entières et respecter min_nodes <= node_count <= max_nodes."
  }
}

variable "primary_gpu_pool" {
  description = "Pool dont le profil matériel est exporté dans AISIA_HARDWARE_PROFILE (sortie `aisia_env`). Vide = premier pool par ordre alphabétique."
  type        = string
  default     = ""
  nullable    = false
}
