terraform {
  required_version = ">= 1.5.0"

  required_providers {
    oci = {
      source  = "oracle/oci"
      version = "~> 6.0"
    }
  }
}

# Authentification via ~/.oci/config (généré par `oci setup config`)
provider "oci" {
  region              = var.region
  config_file_profile = var.config_file_profile
}
