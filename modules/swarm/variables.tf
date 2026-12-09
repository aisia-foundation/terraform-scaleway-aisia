###############################################################################
# AISIA Terraform Scaleway — variables
#
# Contrat NORMALISÉ v6.14.1 : les 13 variables communes ci-dessous sont
# identiques (noms + types + defaults cloud-agnostiques) à tous les clouds ×
# substrats (référence : infra/terraform/gcp/{k8s,swarm}). Les defaults
# spécifiques au cloud (region, instance_flavor, substrate) sont adaptés à Scaleway.
###############################################################################

# ── Contrat normalisé (commun à tous les clouds) ───────────────────────────
variable "org_id" {
  description = "Identifiant de l'organisation AISIA (tenant)."
  type        = string
}

variable "service_key" {
  description = "Brique déployée (C1..C11, cf. aisia_deployable_services)."
  type        = string
}

variable "runtime_kind" {
  description = "edge|compute|compute-gpu|data|ops|security."
  type        = string
  default     = "compute"
}

variable "substrate" {
  description = "Substrat cible (k8s|swarm). Ici : swarm."
  type        = string
  default     = "swarm"
}

variable "profile" {
  description = "Profil de dimensionnement (S|M|L|XL)."
  type        = string
  default     = "S"
}

variable "region" {
  description = "Région Scaleway (fr-par, nl-ams, pl-waw)."
  type        = string
  default     = "fr-par"
}

variable "node_count" {
  description = "Nombre de nœuds workers (le manager est en plus)."
  type        = number
  default     = 1
}

variable "instance_flavor" {
  description = "Type d'Instance Scaleway des nœuds (DEV1-M = 3 vCPU / 4 GB RAM)."
  type        = string
  default     = "DEV1-M"
}

variable "image_registry" {
  description = "Registry des images AISIA."
  type        = string
  default     = "registry.aisia.fr"
}

variable "image_tag" {
  description = "Tag d'image AISIA à déployer."
  type        = string
  default     = "v6.14.50"
}

variable "domain" {
  description = "Domaine custom de l'org (vide = *.aisia.fr)."
  type        = string
  default     = ""
}

variable "tier" {
  description = "Offre (saas|baas|paas)."
  type        = string
  default     = "saas"
}

variable "gpu_enabled" {
  description = "Provisionner un pool GPU (runtime compute-gpu / inférence C4)."
  type        = bool
  default     = false
}

# ── Spécifiques Scaleway ───────────────────────────────────────────────────
variable "access_key" {
  description = "SCW_ACCESS_KEY."
  type        = string
}

variable "secret_key" {
  description = "SCW_SECRET_KEY (sensible)."
  type        = string
  sensitive   = true
}

variable "organization_id" {
  description = "Scaleway Organization ID."
  type        = string
}

variable "project_id" {
  description = "Scaleway Project ID."
  type        = string
}

variable "zone" {
  description = "Zone Scaleway (fr-par-1, fr-par-2, fr-par-3, nl-ams-1)."
  type        = string
  default     = "fr-par-1"
}

variable "cluster_name" {
  description = "Nom logique du cluster (préfixe des ressources)."
  type        = string
  default     = "aisia-scaleway"
}

variable "image" {
  description = "Image Scaleway (ubuntu_jammy = Ubuntu 22.04 LTS)."
  type        = string
  default     = "ubuntu_jammy"
}

variable "ssh_allowed_cidr" {
  description = "CIDR optionnel autorisé pour SSH. Null désactive l'exposition SSH."
  type        = string
  default     = null
  nullable    = true
  validation {
    condition = var.ssh_allowed_cidr == null || (
      trimspace(var.ssh_allowed_cidr) != "" &&
      var.ssh_allowed_cidr != "0.0.0.0/0" &&
      can(cidrhost(var.ssh_allowed_cidr, 0))
    )
    error_message = "ssh_allowed_cidr doit être un CIDR valide et ne peut jamais être 0.0.0.0/0. Omettez-le pour désactiver SSH."
  }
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
#     node_count    Nombre de workers GPU (défaut 1). 0 = pool déclaré mais sans nœud
#                   (mise à l'échelle à zéro manuelle : Swarm n'a pas d'autoscaling d'instances).
#     model_disk_gb Taille (GiB) du disque LOCAL des modèles, monté sur /var/lib/aisia/models
#                   (disque bloc rattaché au nœud, jamais NFS/NAS ; défaut 500).
#
# Le profil matériel résultant est « <gpu_class>-x<gpu_count> » (ex. h100-x8) : c'est la valeur
# exportée dans AISIA_HARDWARE_PROFILE (sortie aisia_env).
# Scaleway : A10G, A100, H200 et MI300X absents. Instances GPU : quota par zone à demander.
variable "gpu_pools" {
  description = "Pools de nœuds GPU optionnels pour exécuter localement les modèles à poids ouverts : map nom du pool vers définition (gpu_class, gpu_count, node_count, disque des modèles…). Vide = aucun GPU, aucun coût. Le profil <classe>-x<n> est exporté dans AISIA_HARDWARE_PROFILE."
  type = map(object({
    gpu_class     = string
    gpu_count     = optional(number, 1)
    node_count    = optional(number, 1)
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
    condition     = alltrue([for p in values(var.gpu_pools) : p.node_count >= 0 && p.model_disk_gb >= 100])
    error_message = "gpu_pools[*] : node_count >= 0 et model_disk_gb >= 100."
  }
}

variable "primary_gpu_pool" {
  description = "Pool dont le profil matériel est exporté dans AISIA_HARDWARE_PROFILE (sortie `aisia_env`). Vide = premier pool par ordre alphabétique."
  type        = string
  default     = ""
  nullable    = false
}

variable "gpu_image" {
  description = "Image des workers GPU. Défaut : label de l'image Scaleway « Ubuntu Jammy GPU OS 12 » (pilotes NVIDIA et NVIDIA Docker préinstallés ; source : https://www.scaleway.com/en/docs/gpu/how-to/use-scratch-storage-h100-instances/). L'image plus récente « Ubuntu Noble GPU OS 13 (NVIDIA) » est documentée mais son label n'a pas pu être vérifié : le renseigner ici après `scw marketplace image list`."
  type        = string
  default     = "ubuntu_jammy_gpu_os_12"
}
