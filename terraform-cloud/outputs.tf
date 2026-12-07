output "public_ips" {
  description = "IP publiques des VM (index 0 = serveur k3s)"
  value       = oci_core_instance.node[*].public_ip
}

output "private_ips" {
  description = "IP privées des VM (utilisées par les agents k3s pour joindre le serveur)"
  value       = oci_core_instance.node[*].private_ip
}

output "ssh_commands" {
  description = "Commandes SSH prêtes à l'emploi"
  value       = [for ip in oci_core_instance.node[*].public_ip : "ssh ubuntu@${ip}"]
}
