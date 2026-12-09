###############################################################################
# terraform-scaleway-aisia/modules/swarm — workers GPU Swarm (Instances GPU).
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
    })
  }

  # Pool dont le profil est exporté (AISIA_HARDWARE_PROFILE).
  gpu_primary_pool = var.primary_gpu_pool != "" ? var.primary_gpu_pool : (length(local.gpu_pools) > 0 ? sort(keys(local.gpu_pools))[0] : "")

  aisia_hardware_profile = local.gpu_primary_pool != "" ? try(local.gpu_pools[local.gpu_primary_pool].profile, "") : ""

  # Profils offerts par ce fournisseur (message d'erreur lisible).
  gpu_profiles_available = join(", ", sort(keys(local.gpu_catalog)))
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


locals {
  # Un worker par (pool, indice) : hostname stable utilisé par cloud-init et par
  # la commande `docker node update`.
  gpu_nodes = merge([
    for pn, p in local.gpu_pools : {
      for i in range(p.node_count) : "${pn}-${i + 1}" => {
        pool          = pn
        hostname      = "${var.cluster_name}-gpu-${pn}-${i + 1}"
        profile       = p.profile
        gpu_class     = p.gpu_class
        gpu_count     = p.gpu_count
        vendor        = p.vendor
        spec          = p.spec
        instance_type = p.instance_type
        disk_gb       = p.model_disk_gb + 100
        spot          = false
      }
    }
  ]...)
}

locals {
  gpu_bootstrap = {
    for k, n in local.gpu_nodes : k => templatefile("${path.module}/templates/gpu-bootstrap.sh.tftpl", {
      admin_user  = ""
      gpu_class   = n.gpu_class
      gpu_count   = n.gpu_count
      profile     = n.profile
      model_dir   = "/var/lib/aisia/models"
      driver_step = "# Image Scaleway « GPU OS » : pilotes NVIDIA et NVIDIA Docker préinstallés, rien à faire."
    })
  }
}

resource "scaleway_instance_ip" "gpu_worker" {
  for_each = local.gpu_nodes
  type     = "routed_ipv4"
}

resource "scaleway_instance_server" "gpu_worker" {
  for_each          = local.gpu_nodes
  name              = each.value.hostname
  type              = each.value.instance_type
  image             = var.gpu_image
  ip_id             = scaleway_instance_ip.gpu_worker[each.key].id
  security_group_id = scaleway_instance_security_group.swarm.id
  user_data = {
    cloud-init = <<-EOT
      #cloud-config
      hostname: ${each.value.hostname}
      manage_etc_hosts: true
      write_files:
        - path: /usr/local/bin/aisia-gpu-bootstrap.sh
          permissions: "0755"
          encoding: b64
          content: ${base64encode(local.gpu_bootstrap[each.key])}
      runcmd:
        - [ /usr/local/bin/aisia-gpu-bootstrap.sh ]
    EOT
  }

  depends_on = [scaleway_instance_server.manager, terraform_data.gpu_pool_guard, terraform_data.gpu_primary_guard]

  private_network {
    pn_id = scaleway_vpc_private_network.aisia.id
  }

  # Disque racine = OS (100 Gio) + disque local des modèles (model_disk_gb).
  root_volume {
    size_in_gb = each.value.disk_gb
  }

  tags = ["aisia", "swarm-gpu-worker", "aisia-${each.value.profile}"]
}
