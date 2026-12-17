<!-- GENERATED:09_publications:start -->
<!--
  GÉNÉRÉ — ne pas éditer à la main.
  Source: scripts/generate/09_publications.py
  Régénérer: python3 scripts/aisia.py regen
  Gate deploy: python3 scripts/release/deploy.py <ver> --mode docs
-->

# terraform-scaleway-aisia

> **v6.14.52** — module registry — bootstrap Scaleway + substrat AISIA

## Cœur d'AISIA (identité produit)

**AISIA** signifie **Artificial Intelligence Smart Integration Architecture**.

AISIA est le **chef d'orchestre IA local-first** en **SaaS, BaaS et PaaS** : une requête entre, le meilleur modèle (local ou cloud) exécute, la réponse sort traçable et gouvernée. Déploiement Terraform sur AWS, Azure, Google Cloud, OVH ou Scaleway — ou instance opérée.

**Fonction première** : orchestrer chaque requête IA en **local-first** (Ollama sur cluster)
puis cloud si nécessaire — via `BanditRouter`, pas un simple reverse-proxy.

**Différenciation** : orchestration local-first — pas un proxy LLM stateless, et pas un proxy d'adresses IP. Le nombre de modèles du tableau est un catalogue daté, pas le nombre de modèles utilisables.

| vs proxy LLM | AISIA |
|--------------|-------|
| 1 provider fixe | **174** moteurs IA |
| Catalogue modèles | **7551** modèles en référence (sans doublon, cloud et local) |
| Modèles locaux configurés (`enabled: true`) | **26** / 103 catalogués |
| Stateless | Qdrant + audit AI Act + multi-tenant |
| SaaS opaque | Déployable Swarm/K8s |

Documentation : [aisia.fr/docs](https://aisia.fr/docs)

Pages publiques : [passerelle IA](https://aisia.fr/passerelle-ia) ·
[proxy LLM](https://aisia.fr/proxy-llm) ·
[comparatif des passerelles](https://aisia.fr/comparatifs/passerelles-llm) ·
[alternative à OpenRouter](https://aisia.fr/alternatives/openrouter) ·
[Claude Code, Cursor, VS Code](https://aisia.fr/integrations/claude-code-cursor-vscode) ·
[produit](https://aisia.fr/produit) ·
[tarifs](https://aisia.fr/pricing) ·
[API](https://aisia.fr/docs/api) ·
[MCP](https://aisia.fr/mcp)

AISIA n'a pas d'organisation sur Hugging Face. Le monolithe produit n'est pas un dépôt public.

```mermaid
flowchart LR
  App[Application] --> AISIA[AISIA orchestration]
  AISIA --> Local[Ollama local]
  AISIA --> Cloud[Providers cloud]
```


---
<!-- GENERATED:09_publications:end -->

## Architecture

```
Scaleway Project
  └─ Kapsule Cluster (type=kapsule, autoscaler balance + scale-down 5m)
       ├─ Node pool "primary" (DEV1-M × node_count, wait_for_pool_ready=true)
       └─ Node pool "gpu"    (L4-1-24G, autoscale 0→4, optionnel — gpu_enabled=true)
```

Région par défaut : `fr-par` (conformité RGPD).

## Usage

```hcl
provider "scaleway" {
  region = "fr-par"
  zone   = "fr-par-1"
  # Credentials via SCW_ACCESS_KEY / SCW_SECRET_KEY / SCW_DEFAULT_PROJECT_ID
}

provider "kubernetes" {
  host  = module.aisia_scw.cluster_endpoint
  token = module.aisia_scw.cluster_token
  cluster_ca_certificate = base64decode(module.aisia_scw.cluster_ca_certificate)
}

# L1 — substrat Kapsule
module "aisia_scw" {
  source  = "aisia-foundation/aisia/scaleway"
  version = "6.14.52"

  org_id      = "acme"
  service_key = "C1"
  image_tag   = "v6.14.52"
  tier        = "saas"

  region      = "fr-par"
  node_count  = 2
  node_type   = "PRO2-S"
}

# L2 — déploiement AISIA
module "aisia_app" {
  source  = "aisia-foundation/cluster/aisia"
  version = "6.14.52"

  image_tag = "v6.14.52"
  tier      = "saas"
  domain    = "acme.aisia.fr"
}
```

## Inputs

| Nom | Description | Type | Défaut | Requis |
|-----|-------------|------|--------|--------|
| `org_id` | Identifiant de l'organisation AISIA (tenant) | `string` | — | oui |
| `service_key` | Brique déployée (C1..C11) | `string` | — | oui |
| `runtime_kind` | edge \| compute \| compute-gpu \| data \| ops \| security | `string` | `"compute"` | non |
| `substrate` | Substrat cible (ce module = k8s) | `string` | `"k8s"` | non |
| `profile` | Profil de dimensionnement (S \| M \| L \| XL) | `string` | `"S"` | non |
| `node_count` | Nombre de nœuds du pool principal Kapsule | `number` | `1` | non |
| `image_registry` | Registry des images AISIA | `string` | `"registry.aisia.fr"` | non |
| `image_tag` | Tag d'image AISIA à déployer | `string` | `"v6.14.52"` | non |
| `domain` | Domaine custom (vide = *.aisia.fr) | `string` | `""` | non |
| `tier` | Offre tarifaire (saas \| baas \| paas) | `string` | `"saas"` | non |
| `gpu_enabled` | Provisionner un pool GPU Kapsule | `bool` | `false` | non |
| `region` | Région Scaleway (fr-par = RGPD) | `string` | `"fr-par"` | non |
| `cluster_name` | Préfixe du cluster Kapsule | `string` | `"aisia-scaleway-k8s"` | non |
| `node_type` | Type d'Instance pool principal (DEV1-M = 3 vCPU / 4 GB ; prod : PRO2-S) | `string` | `"DEV1-M"` | non |
| `k8s_version` | Version Kubernetes Kapsule (ex : 1.30) | `string` | `"1.30"` | non |
| `cni` | CNI Kapsule (cilium \| calico \| flannel \| kilo) | `string` | `"cilium"` | non |
| `gpu_node_type` | Type Instance GPU optionnel (L4-1-24G, RENDER-S) | `string` | `"L4-1-24G"` | non |
| `gpu_pools` | Pools de nœuds GPU optionnels pour les modèles à poids ouverts (voir § GPU) ; vide = aucun GPU | `map(object)` | `{}` | non |
| `primary_gpu_pool` | Pool dont le profil est exporté dans `AISIA_HARDWARE_PROFILE` (vide = premier par ordre alphabétique) | `string` | `""` | non |

## Outputs

| Nom | Description | Sensible |
|-----|-------------|----------|
| `cluster_id` | ID du cluster Kapsule | non |
| `cluster_name` | Nom du cluster Kapsule | non |
| `cluster_endpoint` | Endpoint API server Kapsule (apiserver_url) | oui |
| `kubeconfig` | Kubeconfig complet (config_file) | oui |
| `cluster_token` | Token d'authentification Kapsule | oui |
| `cluster_ca_certificate` | CA certificate Kapsule (base64) | oui |
| `region` | Région Scaleway du déploiement | non |
| `node_count` | Taille du pool principal | non |
| `gpu_pool_enabled` | Pool GPU provisionné ? | non |
| `aisia_hardware_profile` | Profil matériel du pool principal (ex. `h100-x8`), valeur de `AISIA_HARDWARE_PROFILE` | non |
| `aisia_env` | Map d'environnement à passer en `extra_env` à la stack AISIA (`AISIA_HARDWARE_PROFILE`) | non |
| `gpu_pools` | Pools GPU déclarés : profil, type d'instance, GPUs, VRAM, nœuds, liens doc et prix | non |
| `gpu_pricing_urls` | Page de prix officielle du fournisseur par pool (aucun montant dans le module) | non |
| `gpu_model_store_path` | Chemin des modèles sur les nœuds GPU (disque local, jamais NFS) | non |

## GPU : modèles à poids ouverts en local (v6.14.50)

Le module sait provisionner des pools de nœuds GPU **optionnels** pour exécuter localement les modèles à poids ouverts d'AISIA (Ollama, vLLM), des plus petits aux plus grands (multi-GPU). `gpu_pools = {}` (défaut) ne crée **aucune** ressource GPU. Substrats couverts : Kapsule (racine) et `modules/swarm`. L'ancien couple `gpu_enabled` / `gpu_*` (pool unique) est conservé tel quel.

Catalogue des types d'instance, relu sur la documentation officielle du fournisseur le 2026-12-04. Une combinaison absente est **refusée au plan** avec la liste des profils offerts : aucun type non vérifié n'est proposé.

| GPU | GPUs par nœud | Profil AISIA | Type d'instance | Source |
|-----|---------------|--------------|-----------------|--------|
| NVIDIA L4 | 1 | `l4-x1` | `L4-1-24G` | [doc](https://www.scaleway.com/en/docs/gpu/reference-content/choosing-gpu-instance-type/) |
| NVIDIA L4 | 2 | `l4-x2` | `L4-2-24G` | [doc](https://www.scaleway.com/en/docs/gpu/reference-content/choosing-gpu-instance-type/) |
| NVIDIA L4 | 4 | `l4-x4` | `L4-4-24G` | [doc](https://www.scaleway.com/en/docs/gpu/reference-content/choosing-gpu-instance-type/) |
| NVIDIA L4 | 8 | `l4-x8` | `L4-8-24G` | [doc](https://www.scaleway.com/en/docs/gpu/reference-content/choosing-gpu-instance-type/) |
| NVIDIA L40S | 1 | `l40s-x1` | `L40S-1-48G` | [doc](https://www.scaleway.com/en/docs/gpu/reference-content/choosing-gpu-instance-type/) |
| NVIDIA L40S | 2 | `l40s-x2` | `L40S-2-48G` | [doc](https://www.scaleway.com/en/docs/gpu/reference-content/choosing-gpu-instance-type/) |
| NVIDIA L40S | 4 | `l40s-x4` | `L40S-4-48G` | [doc](https://www.scaleway.com/en/docs/gpu/reference-content/choosing-gpu-instance-type/) |
| NVIDIA L40S | 8 | `l40s-x8` | `L40S-8-48G` | [doc](https://www.scaleway.com/en/docs/gpu/reference-content/choosing-gpu-instance-type/) |
| NVIDIA H100 | 1 | `h100-x1` | `H100-1-80G` | [doc](https://www.scaleway.com/en/docs/gpu/reference-content/choosing-gpu-instance-type/) |
| NVIDIA H100 | 2 | `h100-x2` | `H100-2-80G` | [doc](https://www.scaleway.com/en/docs/gpu/reference-content/choosing-gpu-instance-type/) |
| NVIDIA H100 | 4 | `h100-x4` | `H100-SXM-4-80G` | [doc](https://www.scaleway.com/en/docs/gpu/reference-content/choosing-gpu-instance-type/) |
| NVIDIA H100 | 8 | `h100-x8` | `H100-SXM-8-80G` | [doc](https://www.scaleway.com/en/docs/gpu/reference-content/choosing-gpu-instance-type/) |

**Classes absentes chez ce fournisseur :** A10G, A100, H200, MI300X : aucune offre. (B300-SXM-8-288G existe mais n'est pas une classe AISIA.) H100 : 1 et 2 GPU en PCIe, 4 et 8 GPU en SXM/NVLink.

### Variables

| Variable | Rôle |
|----------|------|
| `gpu_pools` | Map `nom => { gpu_class, gpu_count, node_count, … }`. `gpu_class` : `l4`, `a10g`, `l40s`, `a100-40g`, `a100-80g`, `h100`, `h200`, `mi300x` ; `gpu_count` : 1, 2, 4 ou 8 ; `node_count` : nombre de nœuds ; `min_nodes` / `max_nodes` (K8s) : bornes de l'autoscaling, `min_nodes = 0` = mise à l'échelle à zéro ; `model_disk_gb` : disque local des modèles (défaut 500 Gio ; disque racine = 100 Gio d'OS + `model_disk_gb`) ; `spot` quand le fournisseur le permet. |
| `primary_gpu_pool` | Pool dont le profil est exporté dans `AISIA_HARDWARE_PROFILE` (défaut : premier pool par ordre alphabétique). |

Mise à l'échelle à zéro : Kapsule : autoscaler intégré, `min_nodes = 0` permet le zéro nœud. Swarm : `node_count = 0` = pool sans nœud.

### Pilotes, toolkit et runtime

Kapsule : le GPU Operator NVIDIA est installé par Scaleway sur tout pool GPU (pilote, toolkit, device plugin). Swarm : image Scaleway GPU OS (`gpu_image`, défaut `ubuntu_jammy_gpu_os_12`, pilotes NVIDIA et NVIDIA Docker préinstallés) ; le label de l'image plus récente « Ubuntu Noble GPU OS 13 » n'a pas pu être vérifié.

### Placement et profil matériel

Le profil `<classe>-x<n>` (ex. `h100-x8`, `l4-x1`) est la valeur de **`AISIA_HARDWARE_PROFILE`**. La sortie `aisia_env` la fournit à la stack : `extra_env = module.<cluster>.aisia_env` sur `terraform-aisia-cluster` ou `terraform-aisia-swarm`.

Étiquettes posées sur les nœuds GPU (à cibler dans les contraintes de placement des services Ollama et vLLM) :

| Substrat | Étiquettes |
|----------|------------|
| Kubernetes | `aisia_pool=gpu`, `aisia_gpu=yes`, `aisia_gpu_class`, `aisia_gpu_count`, `aisia_gpu_vendor`, `aisia_hardware_profile`, `aisia_ollama_cloud=yes`, `aisia_vllm=yes` (préfixe `aisia.fr/`, clés avec tirets) ; taint `nvidia.com/gpu=present:NoSchedule` (`amd.com/gpu` pour MI300X). |
| Swarm | Étiquettes **moteur** posées par cloud-init (`engine.labels.aisia.*`) ; étiquettes **de nœud** (`node.labels.aisia.gpu`, `aisia.gpu_class`, `aisia.gpu_count`, `aisia.gpu_vendor`, `aisia.hardware_profile`, `aisia.ollama_cloud=yes`, `aisia.vllm=yes`) à poser depuis un manager avec les commandes de la sortie `gpu_swarm_label_commands` après le join. |

### Stockage des modèles

Les modèles vivent sur le **disque local du nœud** (`/var/lib/aisia/models`, sortie `gpu_model_store_path`), jamais sur NFS/NAS : les datastores et les poids actifs restent sur disque local, conformément à la règle de localité du projet.

### Coût

Aucun prix n'est stocké dans ce module (il dépend de la région, du contrat et du moment). La sortie `gpu_pricing_urls` renvoie, par pool, la page de prix officielle : https://www.scaleway.com/en/pricing/

### Exemples

- `examples/gpu-small` : 1× L4 ;
- `examples/gpu-large` : 8× H100.

### Ce qu'un `validate` ne prouve pas

Quota GPU du compte, disponibilité du type dans la région/zone, pilote réellement chargé (`nvidia-smi -L` sur le nœud) et placement effectif des services. Quota d'Instances GPU par zone à demander ; labels/taints du pool Kapsule exigent le provider `scaleway >= 2.76`.

## Prérequis

- OpenTofu >= 1.5 ou Terraform >= 1.5
- Provider `scaleway/scaleway ~> 2.40`
- Credentials Scaleway via env vars `SCW_ACCESS_KEY` / `SCW_SECRET_KEY` /
  `SCW_DEFAULT_ORGANIZATION_ID` / `SCW_DEFAULT_PROJECT_ID`
- Module `aisia-foundation/cluster/aisia`, à la même version que ce module (voir « Usage »), pour déployer l'application

## Licence

[Mozilla Public License 2.0](LICENSE) — Copyright (c) 2026 AISIA (Sébastien Lambert).

## Référence des variables & sorties (auto-générée)

<!-- BEGIN_TF_DOCS -->
### Inputs (parité `variables.tf`)

| Name | Type | Default | Description |
|------|------|---------|-------------|
| `org_id` | `string` | `—` | Identifiant de l'organisation AISIA (tenant). |
| `service_key` | `string` | `—` | Brique déployée (C1..C11). |
| `runtime_kind` | `string` | `"compute"` | edge | compute | compute-gpu | data | ops | security. |
| `substrate` | `string` | `"k8s"` | Substrat cible. Ce module provisionne le substrat 'k8s' (Kapsule). |
| `profile` | `string` | `"S"` | Profil de dimensionnement (S | M | L | XL). |
| `node_count` | `number` | `1` | Nombre de nœuds du pool Kapsule principal. |
| `image_registry` | `string` | `"registry.aisia.fr"` | Registry des images AISIA (utilisé pour les tags Kapsule ; app via terraform-aisia-cluster). |
| `image_tag` | `string` | `"v6.14.52"` | Tag d'image AISIA à déployer (ex. v6.14.52). |
| `domain` | `string` | `""` | Domaine custom de l'org (vide = *.aisia.fr). |
| `tier` | `string` | `"saas"` | Offre tarifaire AISIA (saas | baas | paas). |
| `gpu_enabled` | `bool` | `false` | Provisionner un pool GPU Kapsule (type gpu_node_type par défaut). |
| `region` | `string` | `"fr-par"` | Région Scaleway Kapsule (fr-par par défaut pour conformité RGPD). |
| `cluster_name` | `string` | `"aisia-scaleway-k8s"` | Nom logique du cluster Kapsule (préfixe des ressources). |
| `node_type` | `string` | `"DEV1-M"` | Type d'Instance des nœuds du pool principal (DEV1-M = 3 vCPU / 4 GB ; prod : PRO2-S). |
| `k8s_version` | `string` | `"1.30"` | Version Kubernetes Kapsule (ex : 1.30). |
| `cni` | `string` | `"cilium"` | CNI du cluster Kapsule (cilium | calico | flannel | kilo). |
| `gpu_node_type` | `string` | `"L4-1-24G"` | Type d'Instance GPU du pool optionnel (L4-1-24G, RENDER-S, ...). |
| `gpu_pools` | `map(object({` | `{}` | Pools de nœuds GPU optionnels pour exécuter localement les modèles à poids ouverts : map nom du pool vers définition (gpu_class, gpu_count, node_count, disque des modèles…). Vide = aucun GPU, aucun coût. Le profil <classe>-x<n> est exporté dans AISIA_HARDWARE_PROFILE. |
| `primary_gpu_pool` | `string` | `""` | Pool dont le profil matériel est exporté dans AISIA_HARDWARE_PROFILE (sortie `aisia_env`). Vide = premier pool par ordre alphabétique. |

### Outputs (parité `outputs.tf`)

| Name | Description |
|------|-------------|
| `cluster_id` | ID du cluster Kapsule. |
| `cluster_name` | Nom du cluster Kapsule. |
| `cluster_endpoint` | Endpoint (apiserver_url) du control plane Kapsule. |
| `kubeconfig` | Kubeconfig complet du cluster Kapsule (sensible — stocker dans un secret). |
| `cluster_token` | Token d'authentification Kapsule (sensible). |
| `cluster_ca_certificate` | CA certificate Kapsule (base64). |
| `region` | Région Scaleway du déploiement. |
| `node_count` | Taille du pool de nœuds principal. |
| `gpu_pool_enabled` | Un pool GPU a-t-il été provisionné ? |
| `aisia_hardware_profile` | Profil matériel AISIA du pool principal (ex. h100-x8), vide sans pool GPU. Valeur de AISIA_HARDWARE_PROFILE. |
| `aisia_env` | Variables d'environnement à passer à la stack AISIA (extra_env de terraform-aisia-cluster / terraform-aisia-swarm) : AISIA_HARDWARE_PROFILE. Vide sans pool GPU. |
| `gpu_pools` | Pools GPU déclarés : profil, type d'instance fournisseur, GPUs par nœud, VRAM par GPU, nombre de nœuds et liens (documentation, prix officiel). |
| `gpu_pricing_urls` | Page de prix officielle du fournisseur par pool GPU. Aucun prix n'est stocké dans ce module : le tarif dépend de la région, du contrat et du moment. |
| `gpu_model_store_path` | Chemin des modèles sur les nœuds GPU (disque local, jamais NFS). |
<!-- END_TF_DOCS -->

<!-- TF-MODULE-DOCS:09_publications -->
## Documentation AISIA

- **Documentation produit** : [aisia.fr/docs](https://aisia.fr/docs)
- **Référence API** : [aisia.fr/docs/api](https://aisia.fr/docs/api)
- **Provider Terraform** : [aisia-foundation/aisia](https://registry.terraform.io/providers/aisia-foundation/aisia/latest/docs)
- **Guide d'implémentation** : [getting-started](https://registry.terraform.io/providers/aisia-foundation/aisia/latest/docs/guides/getting-started)
- **Version du module** : **v6.14.52**

<!-- TF-REGISTRY-STATUS -->
## Version et registre public

Cette page documente la version **v6.14.52**, commune au provider et aux modules. La page du registre indique la dernière version publiée.

| Artefact | Registre public |
|----------|-----------------|
| Provider `aisia-foundation/aisia` | [page du registre](https://registry.terraform.io/providers/aisia-foundation/aisia/latest/docs) |
| Module `terraform-aisia-cluster` (`aisia-foundation/cluster/aisia`) | [page du registre](https://registry.terraform.io/modules/aisia-foundation/cluster/aisia/latest) |
| Module `terraform-aisia-swarm` (`aisia-foundation/swarm/aisia`) | [page du registre](https://registry.terraform.io/modules/aisia-foundation/swarm/aisia/latest) |
| Module `terraform-aws-aisia` (`aisia-foundation/aisia/aws`) | [page du registre](https://registry.terraform.io/modules/aisia-foundation/aisia/aws/latest) |
| Module `terraform-azure-aisia` (`aisia-foundation/aisia/azure`) | [page du registre](https://registry.terraform.io/modules/aisia-foundation/aisia/azure/latest) |
| Module `terraform-google-aisia` (`aisia-foundation/aisia/google`) | [page du registre](https://registry.terraform.io/modules/aisia-foundation/aisia/google/latest) |
| Module `terraform-ovh-aisia` (`aisia-foundation/aisia/ovh`) | [page du registre](https://registry.terraform.io/modules/aisia-foundation/aisia/ovh/latest) |
| Module `terraform-scaleway-aisia` (`aisia-foundation/aisia/scaleway`) | [page du registre](https://registry.terraform.io/modules/aisia-foundation/aisia/scaleway/latest) |

Une version publiée ne dit pas que le produit est complet.

**Niveau de preuve** : seuls `terraform validate` et `terraform plan` sont visés par la preuve ; **aucun `apply` réel** n'a été exécuté sur un cloud (un `apply` sur AWS, Azure et Google est décidé depuis le 2026-11-30 et attend les comptes et le plafond de dépense du fondateur). Preuve reproductible : `scripts/ops/terraform_plan_proof.py --execute` (rapport daté par exemple de module ; un `plan` non rejoué ou qui exige des identifiants reste NON TESTÉ ou ÉCHOUÉ, jamais présenté comme réussi).

