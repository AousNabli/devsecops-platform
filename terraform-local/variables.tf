variable "kubeconfig_path" {
  description = "Chemin vers le kubeconfig exporté par Ansible (relatif au dossier terraform-local)"
  type        = string
  default     = "../kubeconfig.yaml"
}

variable "server_ip" {
  description = "IP privée de la VM k3s-server (sert uniquement à afficher les URL)"
  type        = string
  default     = "192.168.56.10"
}

variable "grafana_admin_password" {
  description = "Mot de passe administrateur de Grafana (à définir dans terraform.tfvars, jamais dans git)"
  type        = string
  sensitive   = true
}
