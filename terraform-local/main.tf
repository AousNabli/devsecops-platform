resource "kubernetes_namespace" "argocd" {
  metadata {
    name = "argocd"
  }
}

resource "kubernetes_namespace" "monitoring" {
  metadata {
    name = "monitoring"
  }
}

# ---------------------------------------------------------------------------
# Argo CD : moteur GitOps. Interface sur http://<server_ip>:30080
# ---------------------------------------------------------------------------
resource "helm_release" "argocd" {
  name       = "argocd"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argo-cd"
  namespace  = kubernetes_namespace.argocd.metadata[0].name
  timeout    = 600

  values = [yamlencode({
    configs = {
      params = {
        # Pas de TLS en interne : l'interface est servie en HTTP sur le réseau privé de ton PC.
        "server.insecure" = true
      }
    }
    server = {
      service = {
        type         = "NodePort"
        nodePortHttp = 30080
      }
    }
  })]
}

# ---------------------------------------------------------------------------
# kube-prometheus-stack : Prometheus + Alertmanager + Grafana + règles de base.
# Grafana sur http://<server_ip>:30030
# Les ressources sont limitées car le cluster n'a qu'un nœud de 5 Go de RAM.
# ---------------------------------------------------------------------------
resource "helm_release" "kube_prometheus_stack" {
  name       = "kube-prometheus-stack"
  repository = "https://prometheus-community.github.io/helm-charts"
  chart      = "kube-prometheus-stack"
  namespace  = kubernetes_namespace.monitoring.metadata[0].name
  timeout    = 900

  values = [yamlencode({
    grafana = {
      adminPassword = var.grafana_admin_password
      service = {
        type     = "NodePort"
        nodePort = 30030
      }
    }

    prometheus = {
      prometheusSpec = {
        retention = "3d"
        resources = {
          requests = { cpu = "100m", memory = "400Mi" }
          limits   = { memory = "1Gi" }
        }
      }
    }

    alertmanager = {
      alertmanagerSpec = {
        resources = {
          requests = { memory = "50Mi" }
          limits   = { memory = "128Mi" }
        }
      }
    }

    # k3s embarque ces composants dans un seul processus : on évite de fausses alertes
    # « TargetDown » sur des cibles qu'on ne peut pas scraper comme dans un cluster kubeadm.
    kubeEtcd              = { enabled = false }
    kubeControllerManager = { enabled = false }
    kubeScheduler         = { enabled = false }
    kubeProxy             = { enabled = false }
  })]
}
