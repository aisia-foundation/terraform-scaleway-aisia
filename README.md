<!-- GENERATED:09_publications:start -->
<!--
  GÉNÉRÉ — ne pas éditer à la main.
  Source: scripts/generate/09_publications.py
  Régénérer: python3 scripts/aisia.py regen
  Gate deploy: python3 scripts/release/deploy.py <ver> --mode docs
-->

# terraform-scaleway-aisia

> **Runtime mesuré le 8 décembre 2026** : `/health` **v6.14.49**. Registry public **6.14.49**, publié le 3 décembre 2026. Le code privé du monolithe est **v6.14.50** et n'est pas cette publication. Le tableau est un catalogue daté, pas un nombre de modèles utilisables — module registry — bootstrap Scaleway + substrat AISIA

## Cœur d'AISIA (identité produit)

AISIA est le **chef d'orchestre IA local-first** en **SaaS, BaaS et PaaS** : une requête entre, le meilleur modèle (local ou cloud) exécute, la réponse sort traçable et gouvernée. Déploiement Terraform sur AWS, Azure, Google Cloud, OVH ou Scaleway — ou instance opérée.

**Fonction première** : orchestrer chaque requête IA en **local-first** (Ollama sur cluster)
puis cloud si nécessaire — via `BanditRouter`, pas un simple reverse-proxy.

**Différenciation** : orchestration local-first — pas un proxy LLM stateless, et pas un proxy d'adresses IP. Le nombre de modèles du tableau est un catalogue daté, pas le nombre de modèles utilisables.

| vs proxy LLM | AISIA |
|--------------|-------|
| 1 provider fixe | **174** moteurs IA |
| Catalogue modèles | **9568** modèles |
| Modèles locaux dans ce catalogue daté | **44** / 167 catalogués |
| Stateless | Qdrant + audit AI Act + multi-tenant |
| SaaS opaque | Déployable Swarm/K8s — runtime mesuré **v6.14.49** le 8 décembre 2026 |

Documentation : [README racine](../../../../README.md) ·
[Product Identity](../../../../specification/03-Project-State/Product-Identity-AISIA.md)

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
  version = "6.14.49"

  org_id      = "acme"
  service_key = "C1"
  image_tag   = "v6.14.49"
  tier        = "saas"

  region      = "fr-par"
  node_count  = 2
  node_type   = "PRO2-S"
}

# L2 — déploiement AISIA
module "aisia_app" {
  source  = "aisia-foundation/cluster/aisia"
  version = "6.14.49"

  image_tag = "v6.14.49"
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
| `image_tag` | Tag d'image AISIA à déployer | `string` | `"v6.14.49"` | non |
| `domain` | Domaine custom (vide = *.aisia.fr) | `string` | `""` | non |
| `tier` | Offre tarifaire (saas \| baas \| paas) | `string` | `"saas"` | non |
| `gpu_enabled` | Provisionner un pool GPU Kapsule | `bool` | `false` | non |
| `region` | Région Scaleway (fr-par = RGPD) | `string` | `"fr-par"` | non |
| `cluster_name` | Préfixe du cluster Kapsule | `string` | `"aisia-scaleway-k8s"` | non |
| `node_type` | Type d'Instance pool principal (DEV1-M = 3 vCPU / 4 GB ; prod : PRO2-S) | `string` | `"DEV1-M"` | non |
| `k8s_version` | Version Kubernetes Kapsule (ex : 1.30) | `string` | `"1.30"` | non |
| `cni` | CNI Kapsule (cilium \| calico \| flannel \| kilo) | `string` | `"cilium"` | non |
| `gpu_node_type` | Type Instance GPU optionnel (L4-1-24G, RENDER-S) | `string` | `"L4-1-24G"` | non |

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

## Prérequis

- OpenTofu >= 1.5 ou Terraform >= 1.5
- Provider `scaleway/scaleway ~> 2.40`
- Credentials Scaleway via env vars `SCW_ACCESS_KEY` / `SCW_SECRET_KEY` /
  `SCW_DEFAULT_ORGANIZATION_ID` / `SCW_DEFAULT_PROJECT_ID`
- Module `aisia-foundation/cluster/aisia` 6.14.1 pour déployer l'application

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
| `image_tag` | `string` | `"v6.14.49"` | Tag d'image AISIA à déployer (ex. v6.14.49). |
| `domain` | `string` | `""` | Domaine custom de l'org (vide = *.aisia.fr). |
| `tier` | `string` | `"saas"` | Offre tarifaire AISIA (saas | baas | paas). |
| `gpu_enabled` | `bool` | `false` | Provisionner un pool GPU Kapsule (type gpu_node_type par défaut). |
| `region` | `string` | `"fr-par"` | Région Scaleway Kapsule (fr-par par défaut pour conformité RGPD). |
| `cluster_name` | `string` | `"aisia-scaleway-k8s"` | Nom logique du cluster Kapsule (préfixe des ressources). |
| `node_type` | `string` | `"DEV1-M"` | Type d'Instance des nœuds du pool principal (DEV1-M = 3 vCPU / 4 GB ; prod : PRO2-S). |
| `k8s_version` | `string` | `"1.30"` | Version Kubernetes Kapsule (ex : 1.30). |
| `cni` | `string` | `"cilium"` | CNI du cluster Kapsule (cilium | calico | flannel | kilo). |
| `gpu_node_type` | `string` | `"L4-1-24G"` | Type d'Instance GPU du pool optionnel (L4-1-24G, RENDER-S, ...). |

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
<!-- END_TF_DOCS -->

<!-- TF-MODULE-DOCS:09_publications -->
## Documentation AISIA

- **Documentation produit** : [aisia.fr/docs](https://aisia.fr/docs)
- **Référence API** : [api.aisia.fr/docs](https://api.aisia.fr/docs)
- **Provider Terraform** : [aisia-foundation/aisia](https://registry.terraform.io/providers/aisia-foundation/aisia/latest/docs)
- **Guide d'implémentation** : [getting-started](https://registry.terraform.io/providers/aisia-foundation/aisia/latest/docs/guides/getting-started)
- **Version module / code** : **v6.14.49**
- **PROD LIVE documentaire** : **v6.14.49** (runtime mesuré le 8 décembre 2026 ; le code privé du monolithe est v6.14.50 et n'est pas cette publication)

<!-- TF-REGISTRY-STATUS -->
## Statut publication registry (honnête)

> Mesuré à la régénération docs · **version code TF** **v6.14.49** (`VERSION` modules + provider) · runtime mesuré **v6.14.49** le 8 décembre 2026.

| Artefact | Repo | Public registry.terraform.io |
|----------|------|------------------------------|
| Provider `aisia-foundation/aisia` | `6.14.49` | **6.14.49** |
| Module `terraform-aisia-cluster` (`cluster/aisia`) | `6.14.49` | **6.14.49** |
| Module `terraform-aisia-swarm` (`swarm/aisia`) | `6.14.49` | **6.14.49** |
| Module `terraform-aws-aisia` (`aisia/aws`) | `6.14.49` | **6.14.49** |
| Module `terraform-azure-aisia` (`aisia/azure`) | `6.14.49` | **6.14.49** |
| Module `terraform-google-aisia` (`aisia/google`) | `6.14.49` | **6.14.49** |
| Module `terraform-ovh-aisia` (`aisia/ovh`) | `6.14.49` | **6.14.49** |
| Module `terraform-scaleway-aisia` (`aisia/scaleway`) | `6.14.49` | **6.14.49** |

HCP privé (`app.terraform.io/AISIA`) : modules + provider publiés via `scripts/ops/publish_terraform.sh --apply` (mesuré hors ce tableau). Le module Google public se vérifie sur l'API registry avant d'écrire une couverture. Une version publiée ne dit pas que le produit est complet.

**Niveau de preuve** : seuls `terraform validate` et `terraform plan` sont visés par la preuve ; **aucun `apply` réel** n'a été exécuté sur un cloud (un `apply` sur AWS, Azure et Google est décidé depuis le 2026-11-30 et attend les comptes et le plafond de dépense du fondateur). Preuve reproductible : `scripts/ops/terraform_plan_proof.py --execute` (rapport daté par exemple de module ; un `plan` non rejoué ou qui exige des identifiants reste NON TESTÉ ou ÉCHOUÉ, jamais présenté comme réussi).

