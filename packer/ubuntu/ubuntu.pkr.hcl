packer {
  required_plugins {
    qemu = {
      source  = "github.com/hashicorp/qemu"
      version = ">= 1.1.4"
    }
  }
}

variable "source_url" {
  type    = string
}

variable "source_checksum" {
  type    = string
}

variable "output_name" {
  type    = string
}

variable "packages" {
  type    = list(string)
  default = ["qemu-guest-agent", "cloud-init"]
}

source "qemu" "ubuntu" {
  iso_url          = var.source_url
  iso_checksum     = var.source_checksum
  disk_image       = true
  skip_resize_disk = true

  output_directory = "output"
  vm_name          = var.output_name
  format           = "qcow2"
  disk_compression = true
  accelerator      = "kvm"
  headless         = true

  memory = 2048
  cpus   = 2

  # Cloud-init NoCloud seed for SSH access during build
  cd_content = {
    "meta-data" = ""
    "user-data" = <<-EOF
      #cloud-config
      password: packer
      chpasswd:
        expire: false
      ssh_pwauth: true
    EOF
  }
  cd_label = "cidata"

  ssh_username    = "ubuntu"
  ssh_password    = "packer"
  ssh_timeout     = "5m"
  shutdown_command = "sudo shutdown -P now"
}

build {
  sources = ["source.qemu.ubuntu"]

  provisioner "shell" {
    environment_vars = [
      "DEBIAN_FRONTEND=noninteractive",
      "NEEDRESTART_MODE=a",
    ]
    inline = [
      "sudo -E apt-get update",
      "sudo -E apt-get install -y ${join(" ", var.packages)}",
      "sudo apt-get clean",
    ]
  }

  provisioner "shell" {
    inline = [
      "sudo cloud-init clean --logs",
      "sudo truncate -s 0 /etc/machine-id",
    ]
  }
}