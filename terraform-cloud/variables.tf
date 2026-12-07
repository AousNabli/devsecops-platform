variable "region" {
  description = "Région OCI de ton compte (ex: eu-frankfurt-1). C'est ta région d'origine, choisie à l'inscription."
  type        = string
}

variable "config_file_profile" {
  description = "Profil dans ~/.oci/config"
  type        = string
  default     = "DEFAULT"
}

variable "tenancy_ocid" {
  description = "OCID de la tenancy (sert à lister les availability domains)"
  type        = string
}

variable "compartment_ocid" {
  description = "OCID du compartiment où créer les ressources (tu peux réutiliser la tenancy racine)"
  type        = string
}

variable "ssh_public_key_path" {
  description = "Chemin vers ta clé publique SSH"
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}

variable "allowed_ssh_cidr" {
  description = "IP autorisée en SSH, au format CIDR (ex: 41.x.x.x/32). Évite 0.0.0.0/0."
  type        = string
}

variable "node_count" {
  description = "Nombre de VM (1 serveur k3s + agents). Always Free : 4 OCPU / 24 Go au total."
  type        = number
  default     = 2
}

variable "node_ocpus" {
  description = "OCPU par VM. node_count x node_ocpus doit rester <= 4."
  type        = number
  default     = 2
}

variable "node_memory_gbs" {
  description = "RAM (Go) par VM. node_count x node_memory_gbs doit rester <= 24."
  type        = number
  default     = 12
}

variable "boot_volume_gbs" {
  description = "Taille du disque de démarrage par VM (min 47 Go, total gratuit : 200 Go)"
  type        = number
  default     = 50
}

variable "availability_domain_index" {
  description = "Index de l'availability domain. Si 'Out of host capacity', essaie 1 ou 2."
  type        = number
  default     = 0
}

variable "project_name" {
  description = "Préfixe pour nommer les ressources"
  type        = string
  default     = "devsecops-platform"
}
