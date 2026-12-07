# DevSecOps Platform : Kubernetes, GitOps et observabilité

Plateforme DevSecOps complète, construite en Infrastructure as Code.
**Phase 1 (locale, 0 $)** : 2 VM sur ton PC avec Vagrant et Ansible.
**Phase 2 (cloud)** : même projet déployé avec Terraform sur un fournisseur cloud (dossier `terraform-cloud/`).

## Architecture cible

```
 git push
    │
    ▼
┌────────────┐   scan Trivy    ┌──────────────┐
│  CI/CD     │ ──────────────► │  Registry    │
│ build/test │                 │  (images)    │
└────────────┘                 └──────┬───────┘
                                      │ GitOps
                                      ▼
┌─────────────────────────────────────────────┐
│  2 VM Ubuntu (VirtualBox ou VMware)          │
│   k3s server ◄──► k3s agent                  │
│        │                                     │
│   Argo CD ─► app    Prometheus + Grafana     │
└─────────────────────────────────────────────┘
```

## Stack

Vagrant · Ansible · k3s · Helm · Terraform · GitLab CI / GitHub Actions · Trivy · Argo CD · Prometheus · Grafana

## Structure du dépôt

```
.
├── Vagrantfile          # 2 VM Ubuntu 22.04 (VirtualBox ou VMware Workstation)
├── ansible/
│   └── k3s.yml          # installe k3s (serveur ou agent)
├── app/                 # étape 3 : application FastAPI + tests + Dockerfile non-root
├── .github/workflows/   # étape 3 : pipeline CI (ci.yml)
├── deploy/              # étape 4 : manifestes Kubernetes surveillés par Argo CD
├── argocd/              # étape 4 : Application Argo CD
├── terraform-local/     # étape 2 : Argo CD + Prometheus + Grafana dans le cluster (Helm)
├── terraform-cloud/     # phase cloud : VM + réseau sur OCI (IaC cloud)
└── README.md
```

## Feuille de route

- [x] 1. VM locales (Vagrant) + k3s (Ansible) : cluster à un nœud opérationnel
- [x] 2. Terraform : déployer Argo CD, Prometheus et Grafana dans le cluster (providers `kubernetes` et `helm`)
- [x] 3. Pipeline CI (GitHub Actions) : tests, build, scan Trivy bloquant, push GHCR
- [x] 4. GitOps : déploiement automatique de l'application avec Argo CD
- [x] 5. Monitoring : dashboards Grafana, 1 ou 2 alertes
- [ ] 6. Phase cloud : Terraform pour VM et réseau, démo publique
- [ ] 7. Documentation : schéma, captures, retour d'expérience

## Étape 1 : démarrer

### Prérequis

- [Vagrant](https://developer.hashicorp.com/vagrant/install)
- VirtualBox **ou** VMware Workstation Pro (choisis-en un seul pour commencer)
- 16 Go de RAM recommandés : serveur 5 Go + agent 4 Go par défaut
- [kubectl](https://kubernetes.io/docs/tasks/tools/) pour piloter le cluster depuis ton PC

### Lancer le cluster

Avec VirtualBox :

```bash
vagrant up --provider=virtualbox
```

Avec VMware Workstation Pro (plugin et utilitaire Vagrant VMware requis) :

```bash
vagrant plugin install vagrant-vmware-desktop
vagrant up --provider=vmware_desktop
```

Pour ajuster les ressources :

```bash
# Linux / macOS / Git Bash
SERVER_MEMORY=4096 AGENT_MEMORY=3072 vagrant up --provider=virtualbox
```

```powershell
# PowerShell
$env:SERVER_MEMORY="4096"; $env:AGENT_MEMORY="3072"; vagrant up --provider=virtualbox
```

### Vérifier

Le serveur exporte un fichier `kubeconfig.yaml` à la racine du dépôt.

```bash
export KUBECONFIG=$PWD/kubeconfig.yaml      # PowerShell : $env:KUBECONFIG="$PWD\kubeconfig.yaml"
kubectl get nodes
```

Tu dois voir `k3s-server` et `k3s-agent-1` en état `Ready`.

### Arrêter ou supprimer

```bash
vagrant halt       # éteint les VM, garde l'état
vagrant destroy -f # supprime tout
```

## Comment ça marche

1. Vagrant crée les 2 VM avec une IP privée fixe (`192.168.56.10` et `.11`).
2. Dans chaque VM, Vagrant installe Ansible puis lance `ansible/k3s.yml` en local.
3. Le serveur installe k3s, puis écrit son token et le kubeconfig dans le dossier partagé `/vagrant`.
4. L'agent lit ce token et rejoint le cluster.

## Sécurité

- `.k3s-token` et `kubeconfig.yaml` donnent accès au cluster : ils sont exclus de git (voir `.gitignore`), ne les publie jamais.
- Les VM utilisent un réseau privé : le cluster n'est pas exposé sur Internet.
- À prévoir : scan Trivy en CI, secrets chiffrés, politiques réseau Kubernetes.

## Dépannage

| Problème | Piste |
|---|---|
| `vagrant up` échoue sur la box | Vérifie que `bento/ubuntu-22.04` supporte ton fournisseur, sinon essaie `generic/ubuntu2204`. |
| L'agent ne rejoint pas | Vérifie que `.k3s-token` existe à la racine, puis `vagrant provision k3s-agent-1`. |
| Pas assez de RAM | Réduis `SERVER_MEMORY` et `AGENT_MEMORY`. |
| IP `192.168.56.x` déjà utilisée | Change `SERVER_IP` et `AGENT_IP`. |
| Pods en `ImagePullBackOff`, erreurs `lookup ... Try again` | DNS instable de VirtualBox : le playbook force `1.1.1.1` et `8.8.8.8`. Sur une VM plus ancienne, applique le même réglage dans `/etc/systemd/resolved.conf`. |
