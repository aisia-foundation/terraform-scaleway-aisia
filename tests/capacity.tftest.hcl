# Terraform >= 1.7. Fournisseurs simulés, sans identifiant ni ressource réelle.
mock_provider "scaleway" {
  mock_resource "scaleway_k8s_cluster" {
    defaults = {
      kubeconfig = [{}]
    }
  }
}
mock_provider "random" {}

variables {
  org_id      = "acme"
  service_key = "C1"
  node_count  = 2

}

run "capacity_without_gpu" {
  command = plan
  assert {
    condition     = scaleway_k8s_pool.primary.size == 2 && length(scaleway_k8s_pool.gpu_pool) == 0
    error_message = "Le plan doit respecter la capacité demandée et ne créer aucun pool GPU par défaut."
  }
}

# État éphémère de terraform test, fournisseurs simulés exclusivement.
run "simulate_provisioning" {
  command = apply
  assert {
    condition     = scaleway_k8s_pool.primary.size == 2 && length(scaleway_k8s_pool.gpu_pool) == 0
    error_message = "Le plan doit respecter la capacité demandée et ne créer aucun pool GPU par défaut."
  }
}

run "resize" {
  command = plan
  variables { node_count = 3 }
  assert {
    condition     = scaleway_k8s_pool.primary.size == 3
    error_message = "Le redimensionnement doit suivre node_count."
  }
}

run "reject_fractional_capacity" {
  command = plan
  variables { node_count = 1.5 }
  expect_failures = [var.node_count]
}

run "reject_negative_capacity" {
  command = plan
  variables { node_count = -1 }
  expect_failures = [var.node_count]
}

run "reject_fractional_gpu_nodes" {
  command = plan
  variables {
    gpu_pools = { test = { gpu_class = "l4", node_count = 1.5 } }
  }
  expect_failures = [var.gpu_pools]
}

run "reject_fractional_gpu_minimum" {
  command = plan
  variables {
    gpu_pools = { test = { gpu_class = "l4", min_nodes = 0.5 } }
  }
  expect_failures = [var.gpu_pools]
}

run "reject_fractional_gpu_maximum" {
  command = plan
  variables {
    gpu_pools = { test = { gpu_class = "l4", max_nodes = 1.5 } }
  }
  expect_failures = [var.gpu_pools]
}

run "reject_fractional_gpu_disk" {
  command = plan
  variables {
    gpu_pools = { test = { gpu_class = "l4", model_disk_gb = 100.5 } }
  }
  expect_failures = [var.gpu_pools]
}
