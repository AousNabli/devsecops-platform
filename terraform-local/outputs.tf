output "argocd_url" {
  description = "Interface web d'Argo CD (utilisateur : admin)"
  value       = "http://${var.server_ip}:30080"
}

output "grafana_url" {
  description = "Interface web de Grafana (utilisateur : admin)"
  value       = "http://${var.server_ip}:30030"
}

output "argocd_password_command" {
  description = "Commande pour lire le mot de passe initial d'Argo CD (fonctionne dans cmd et PowerShell)"
  value       = "kubectl -n argocd get secret argocd-initial-admin-secret -o go-template=\"{{.data.password | base64decode}}\""
}
