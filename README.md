# DevSecOps Platform : Kubernetes, GitOps et observabilité

Plateforme DevSecOps construite de bout en bout en Infrastructure as Code, **100 % locale et gratuite** (VirtualBox) :
du `git push` au déploiement automatique sur Kubernetes, avec un scan de sécurité bloquant en CI et de la supervision.

**Stack** : Vagrant · Ansible · k3s · Terraform · Helm · GitHub Actions · Trivy · GHCR · Argo CD · Prometheus · Grafana · FastAPI

## Architecture

![Architecture](docs/images/architecture.png)

Version interactive (Mermaid) :

```mermaid
flowchart LR
    dev([git push]) --> gh[GitHub]
    gh --> ci

    subgraph ci [GitHub Actions]
        direction TB
        t[1. Tests pytest] --> b[2. Build Docker]
        b --> s{3. Scan Trivy<br/>HIGH / CRITICAL}
        s -- OK --> p[4. Push GHCR]
        p --> u[5. Mise à jour du tag<br/>dans deploy/]
    end

    s -- vulnérabilité corrigeable --> stop([Pipeline bloqué])
    u -- commit --> gh

    subgraph vm [VM Vagrant / VirtualBox : k3s]
        argo[Argo CD] --> app[demo-app]
        prom[Prometheus] -- scrape /metrics --> app
        prom --> graf[Grafana]
        prom --> am[Alertes]
    end

    gh -. Argo CD tire depuis Git .-> argo
    p -. image .-> app
```

**Point clé GitOps** : le cluster est local (réseau privé `192.168.56.10`), les runners GitHub ne peuvent pas l'atteindre. La CI ne déploie donc rien : elle écrit le nouveau tag d'image dans Git, et **Argo CD tire** ce changement. Git reste l'unique source de vérité.

## Captures

| Argo CD : application synchronisée | Grafana : ressources du cluster |
|---|---|
| ![Argo CD](docs/images/argocd-synced.png) | ![Grafana](docs/images/grafana-cluster.png) |

## Ce que fait chaque brique

| Couche | Outil | Rôle |
|---|---|---|
| Infrastructure | Vagrant + Ansible | Crée la VM Ubuntu et installe k3s de façon reproductible |
| Plateforme | Terraform + Helm | Déploie Argo CD et kube-prometheus-stack dans le cluster |
| CI | GitHub Actions | Tests, build, scan Trivy, publication de l'image |
| CD | Argo CD | Synchronise le cluster avec le dossier `deploy/` (auto-sync, prune, self-heal) |
| Observabilité | Prometheus + Grafana | Métriques de l'application, dashboard dédié, 2 alertes |

## Choix de sécurité

| Mesure | Détail |
|---|---|
| Scan Trivy **bloquant** | Le pipeline échoue sur toute CVE HIGH/CRITICAL pour laquelle un correctif existe (`ignore-unfixed`). L'image n'est publiée qu'après un scan propre. |
| Chaîne d'approvisionnement | Toutes les actions GitHub sont épinglées par **SHA de commit**, Trivy est fixé en `v0.69.3` (jamais `latest`), suite à la compromission de Trivy en mars 2026 (CVE-2026-33634). |
| Conteneur durci | Utilisateur non-root (UID 10001), filesystem en lecture seule, `drop ALL` capabilities, pas d'escalade de privilèges, profil seccomp `RuntimeDefault`, limites de ressources. |
| Moindre privilège en CI | `contents: read` par défaut ; `packages: write` et `contents: write` uniquement sur les jobs qui en ont besoin. |
| Secrets | `kubeconfig.yaml`, `.k3s-token`, `terraform.tfvars` et l'état Terraform sont exclus de git. |
| Réseau | Cluster sur un réseau privé, non exposé sur Internet. |

## Supervision

- L'application expose `/metrics` (compteur `demo_app_requests_total`, étiqueté par route et code HTTP ; les URL inconnues sont regroupées pour éviter l'explosion de cardinalité).
- `ServiceMonitor` : Prometheus scrape l'application toutes les 15 s.
- Dashboard Grafana « Demo App » chargé automatiquement (ConfigMap) : requêtes/s, erreurs 5xx, instance en ligne, mémoire, CPU.
- Alertes (`PrometheusRule`) :
  - `DemoAppDown` (critical) : aucune instance ne répond depuis 1 minute ;
  - `DemoAppHighErrorRate` (warning) : plus de 5 % d'erreurs 5xx pendant 2 minutes.
- Test réel : passage à `replicas: 0` via Git, l'alerte `DemoAppDown` passe en *Firing*, puis retour à la normale en rétablissant `replicas: 1`.

## Structure du dépôt

```
.
├── Vagrantfile           # VM Ubuntu 22.04 (VirtualBox ou VMware)
├── ansible/k3s.yml       # installe k3s (serveur ou agent), fixe le DNS
├── terraform-local/      # Argo CD + kube-prometheus-stack (providers kubernetes et helm)
├── app/                  # application FastAPI, tests, Dockerfile non-root
├── .github/workflows/    # pipeline CI (ci.yml)
├── deploy/               # manifestes surveillés par Argo CD (app, service, monitoring, dashboard)
├── argocd/               # Application Argo CD
├── terraform-cloud/      # piste future : VM + réseau sur un cloud (non utilisé)
└── docs/images/          # captures d'écran
```

## Reproduire le projet

Prérequis : Vagrant, VirtualBox, Terraform, kubectl, 8 Go de RAM libres pour la VM serveur (5 Go par défaut).

```bash
# 1. Cluster
vagrant up k3s-server --provider=virtualbox

# 2. Plateforme (Argo CD, Prometheus, Grafana)
export KUBECONFIG=$PWD/kubeconfig.yaml     # cmd : set KUBECONFIG=%CD%\kubeconfig.yaml
cd terraform-local
cp terraform.tfvars.example terraform.tfvars   # définir grafana_admin_password
terraform init && terraform apply

# 3. Application : adapter repoURL dans argocd/application.yaml à ton dépôt, pousser sur main,
#    rendre le package GHCR public, puis :
kubectl apply -f argocd/application.yaml
```

| Service | URL |
|---|---|
| Application | http://192.168.56.10:30081 |
| Argo CD | http://192.168.56.10:30080 |
| Grafana | http://192.168.56.10:30030 |

## Retour d'expérience

| Problème rencontré | Cause | Solution |
|---|---|---|
| Nœud agent qui ne démarre pas (timeouts SSH, VM en pause) | Contention entre hyperviseurs et ressources limitées (16 Go) | Cluster à un seul nœud, suffisant pour la démo |
| `terraform apply` en timeout, `ImagePullBackOff` | DNS NAT instable de VirtualBox (`lookup ... Try again`) | DNS publics fixés dans systemd-resolved, automatisé dans Ansible |
| Pipeline bloqué par Trivy (7 CVE HIGH : openssl, libzstd) | Image de base construite avant la publication des correctifs Debian | `apt-get upgrade` dans le Dockerfile ; le scan bloquant a joué son rôle |
| Nœud `NotReady` après une longue période | Veille / ressources de la machine hôte | Attente, puis vérification du kubelet |
| CI ne déclenchait pas le job de mise à jour | Filtre `paths` du workflow | Le fichier `ci.yml` fait partie des chemins surveillés |

## Pistes d'évolution

- Phase cloud : déployer la même plateforme sur un cloud avec `terraform-cloud/`.
- Signature des images (cosign) et SBOM.
- Politiques réseau Kubernetes et gestion chiffrée des secrets (Sealed Secrets).
- Notifications Alertmanager (e-mail ou Slack).
