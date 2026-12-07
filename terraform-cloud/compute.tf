data "oci_identity_availability_domains" "ads" {
  compartment_id = var.tenancy_ocid
}

# Dernière image Ubuntu 22.04 compatible Arm (Ampere A1)
data "oci_core_images" "ubuntu_arm" {
  compartment_id           = var.compartment_ocid
  operating_system         = "Canonical Ubuntu"
  operating_system_version = "22.04"
  shape                    = "VM.Standard.A1.Flex"
  sort_by                  = "TIMECREATED"
  sort_order               = "DESC"
}

resource "oci_core_instance" "node" {
  count = var.node_count

  availability_domain = data.oci_identity_availability_domains.ads.availability_domains[var.availability_domain_index].name
  compartment_id      = var.compartment_ocid
  display_name        = count.index == 0 ? "${var.project_name}-k3s-server" : "${var.project_name}-k3s-agent-${count.index}"
  shape               = "VM.Standard.A1.Flex"

  shape_config {
    ocpus         = var.node_ocpus
    memory_in_gbs = var.node_memory_gbs
  }

  create_vnic_details {
    subnet_id        = oci_core_subnet.public.id
    assign_public_ip = true
  }

  source_details {
    source_type             = "image"
    source_id               = data.oci_core_images.ubuntu_arm.images[0].id
    boot_volume_size_in_gbs = var.boot_volume_gbs
  }

  metadata = {
    ssh_authorized_keys = file(pathexpand(var.ssh_public_key_path))
  }

  freeform_tags = {
    project = var.project_name
    role    = count.index == 0 ? "k3s-server" : "k3s-agent"
  }

  lifecycle {
    # Évite de recréer les VM quand une nouvelle image Ubuntu sort
    ignore_changes = [source_details[0].source_id]
  }
}
