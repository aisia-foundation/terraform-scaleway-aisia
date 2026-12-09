###############################################################################
# terraform-scaleway-aisia — pools GPU (Kapsule).
#
# Pools de nœuds GPU optionnels pour exécuter localement les modèles à poids
# ouverts (Ollama, vLLM) — AISIA v6.14.50. Désactivé par défaut : `gpu_pools = {}`
# ne crée aucune ressource.
#
# Catalogue : types d'instance officiels, vérifiés sur la documentation du
# fournisseur le 2026-12-04. Une classe absente chez ce fournisseur est listée dans
# le README ; aucun type non vérifié n'est proposé. Aucun prix n'est stocké ici :
# la sortie `gpu_pricing_urls` renvoie vers la page de prix officielle.
###############################################################################

locals {
  # Source : https://www.scaleway.com/en/docs/gpu/reference-content/choosing-gpu-instance-type/
  # (page validée par Scaleway le 2025-10-28, relue le 2026-12-04).
  #   L4    L4-1-24G · L4-2-24G · L4-4-24G · L4-8-24G
  #   L40S  L40S-1-48G · L40S-2-48G · L40S-4-48G · L40S-8-48G
  #   H100  H100-1-80G · H100-2-80G (PCIe) · H100-SXM-4-80G · H100-SXM-8-80G (SXM/NVLink)
  # Absent chez Scaleway : A10G, A100, H200, MI300X (B300-SXM-8-288G existe mais n'est pas une classe AISIA).
  gpu_catalog = {
    "l4-x1" = {
      instance_type = "L4-1-24G"
      gpu_count     = 1
      vendor        = "nvidia"
      vram_gb       = 24
      requires_spot = false
      doc_url       = "https://www.scaleway.com/en/docs/gpu/reference-content/choosing-gpu-instance-type/"
      pricing_url   = "https://www.scaleway.com/en/pricing/"
    }
    "l4-x2" = {
      instance_type = "L4-2-24G"
      gpu_count     = 2
      vendor        = "nvidia"
      vram_gb       = 24
      requires_spot = false
      doc_url       = "https://www.scaleway.com/en/docs/gpu/reference-content/choosing-gpu-instance-type/"
      pricing_url   = "https://www.scaleway.com/en/pricing/"
    }
    "l4-x4" = {
      instance_type = "L4-4-24G"
      gpu_count     = 4
      vendor        = "nvidia"
      vram_gb       = 24
      requires_spot = false
      doc_url       = "https://www.scaleway.com/en/docs/gpu/reference-content/choosing-gpu-instance-type/"
      pricing_url   = "https://www.scaleway.com/en/pricing/"
    }
    "l4-x8" = {
      instance_type = "L4-8-24G"
      gpu_count     = 8
      vendor        = "nvidia"
      vram_gb       = 24
      requires_spot = false
      doc_url       = "https://www.scaleway.com/en/docs/gpu/reference-content/choosing-gpu-instance-type/"
      pricing_url   = "https://www.scaleway.com/en/pricing/"
    }
    "l40s-x1" = {
      instance_type = "L40S-1-48G"
      gpu_count     = 1
      vendor        = "nvidia"
      vram_gb       = 48
      requires_spot = false
      doc_url       = "https://www.scaleway.com/en/docs/gpu/reference-content/choosing-gpu-instance-type/"
      pricing_url   = "https://www.scaleway.com/en/pricing/"
    }
    "l40s-x2" = {
      instance_type = "L40S-2-48G"
      gpu_count     = 2
      vendor        = "nvidia"
      vram_gb       = 48
      requires_spot = false
      doc_url       = "https://www.scaleway.com/en/docs/gpu/reference-content/choosing-gpu-instance-type/"
      pricing_url   = "https://www.scaleway.com/en/pricing/"
    }
    "l40s-x4" = {
      instance_type = "L40S-4-48G"
      gpu_count     = 4
      vendor        = "nvidia"
      vram_gb       = 48
      requires_spot = false
      doc_url       = "https://www.scaleway.com/en/docs/gpu/reference-content/choosing-gpu-instance-type/"
      pricing_url   = "https://www.scaleway.com/en/pricing/"
    }
    "l40s-x8" = {
      instance_type = "L40S-8-48G"
      gpu_count     = 8
      vendor        = "nvidia"
      vram_gb       = 48
      requires_spot = false
      doc_url       = "https://www.scaleway.com/en/docs/gpu/reference-content/choosing-gpu-instance-type/"
      pricing_url   = "https://www.scaleway.com/en/pricing/"
    }
    "h100-x1" = {
      instance_type = "H100-1-80G"
      gpu_count     = 1
      vendor        = "nvidia"
      vram_gb       = 80
      requires_spot = false
      doc_url       = "https://www.scaleway.com/en/docs/gpu/reference-content/choosing-gpu-instance-type/"
      pricing_url   = "https://www.scaleway.com/en/pricing/"
    }
    "h100-x2" = {
      instance_type = "H100-2-80G"
      gpu_count     = 2
      vendor        = "nvidia"
      vram_gb       = 80
      requires_spot = false
      doc_url       = "https://www.scaleway.com/en/docs/gpu/reference-content/choosing-gpu-instance-type/"
      pricing_url   = "https://www.scaleway.com/en/pricing/"
    }
    "h100-x4" = {
      instance_type = "H100-SXM-4-80G"
      gpu_count     = 4
      vendor        = "nvidia"
      vram_gb       = 80
      requires_spot = false
      doc_url       = "https://www.scaleway.com/en/docs/gpu/reference-content/choosing-gpu-instance-type/"
      pricing_url   = "https://www.scaleway.com/en/pricing/"
    }
    "h100-x8" = {
      instance_type = "H100-SXM-8-80G"
      gpu_count     = 8
      vendor        = "nvidia"
      vram_gb       = 80
      requires_spot = false
      doc_url       = "https://www.scaleway.com/en/docs/gpu/reference-content/choosing-gpu-instance-type/"
      pricing_url   = "https://www.scaleway.com/en/pricing/"
    }
  }
}

locals {
  gpu_pools = {
    for name, p in var.gpu_pools : name => merge(p, {
      profile       = "${p.gpu_class}-x${p.gpu_count}"
      spec          = lookup(local.gpu_catalog, "${p.gpu_class}-x${p.gpu_count}", null)
      instance_type = try(local.gpu_catalog["${p.gpu_class}-x${p.gpu_count}"].instance_type, "unsupported-${p.gpu_class}-x${p.gpu_count}")
      vendor        = try(local.gpu_catalog["${p.gpu_class}-x${p.gpu_count}"].vendor, "nvidia")
      max_nodes     = coalesce(p.max_nodes, max(p.node_count, 1))
    })
  }

  # Pool dont le profil est exporté (AISIA_HARDWARE_PROFILE).
  gpu_primary_pool = var.primary_gpu_pool != "" ? var.primary_gpu_pool : (length(local.gpu_pools) > 0 ? sort(keys(local.gpu_pools))[0] : "")

  aisia_hardware_profile = local.gpu_primary_pool != "" ? try(local.gpu_pools[local.gpu_primary_pool].profile, "") : ""

  # Profils offerts par ce fournisseur (message d'erreur lisible).
  gpu_profiles_available = join(", ", sort(keys(local.gpu_catalog)))
}

locals {
  # Labels de nœud : le placement des services Ollama et vLLM d'AISIA cible
  # `aisia.fr/ollama-cloud` / `aisia.fr/vllm` ; le profil est lisible par `aisia.fr/hardware-profile`.
  gpu_node_labels = {
    for name, p in local.gpu_pools : name => {
      "aisia.fr/pool"             = "gpu"
      "aisia.fr/gpu"              = "yes"
      "aisia.fr/gpu-class"        = p.gpu_class
      "aisia.fr/gpu-count"        = tostring(p.gpu_count)
      "aisia.fr/gpu-vendor"       = p.vendor
      "aisia.fr/hardware-profile" = p.profile
      "aisia.fr/ollama-cloud"     = "yes"
      "aisia.fr/vllm"             = "yes"
    }
  }
}

# Garde : refuse au plan une classe/combinaison absente du catalogue du fournisseur,
# plutôt que de laisser le fournisseur échouer à l'apply.
resource "terraform_data" "gpu_pool_guard" {
  for_each = local.gpu_pools
  input    = each.value.profile

  lifecycle {
    precondition {
      condition     = each.value.spec != null
      error_message = "Pool ${each.key} : le profil ${each.value.profile} n'existe pas chez ce fournisseur. Profils offerts : ${local.gpu_profiles_available}."
    }
  }
}

resource "terraform_data" "gpu_primary_guard" {
  count = var.primary_gpu_pool != "" ? 1 : 0
  input = var.primary_gpu_pool

  lifecycle {
    precondition {
      condition     = contains(keys(var.gpu_pools), var.primary_gpu_pool)
      error_message = "primary_gpu_pool = ${var.primary_gpu_pool} n'est pas un pool déclaré dans gpu_pools."
    }
  }
}

resource "scaleway_k8s_pool" "gpu_pool" {
  for_each = local.gpu_pools

  cluster_id  = scaleway_k8s_cluster.aisia.id
  name        = "${local.name}-gpu-${each.key}"
  node_type   = each.value.instance_type
  region      = var.region
  autohealing = true

  # Autoscaler intégré de Kapsule : min_size = 0 permet la mise à l'échelle à zéro.
  autoscaling = true
  size        = each.value.node_count
  min_size    = each.value.min_nodes
  max_size    = each.value.max_nodes

  # Disque racine = OS (100 Gio) + disque local des modèles (model_disk_gb).
  root_volume_size_in_gb = each.value.model_disk_gb + 100

  # Le GPU Operator NVIDIA est installé par Scaleway sur tout pool GPU (pilote, toolkit, device plugin).
  # https://www.scaleway.com/en/docs/kubernetes/how-to/use-nvidia-gpu-operator/
  labels = local.gpu_node_labels[each.key]

  taints {
    key    = "nvidia.com/gpu"
    value  = "present"
    effect = "NoSchedule"
  }

  tags = concat(local.tags, ["gpu", "aisia-${each.value.profile}"])

  wait_for_pool_ready = true

  depends_on = [terraform_data.gpu_pool_guard, terraform_data.gpu_primary_guard]

  lifecycle {
    ignore_changes = [size]
  }
}
