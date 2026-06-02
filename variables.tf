variable "project_name" {
  description = "Project name — used as a prefix for all resource names and tags."
  type        = string
  default     = "zemation"
}

variable "location" {
  description = "Azure region to deploy into. eastus and westus2 have the best free-tier availability."
  type        = string
  default     = "eastus"
}

variable "vm_size" {
  description = "VM SKU. Standard_B1s = free tier (750 hrs/month, 12 months). Do not change to stay free."
  type        = string
  default     = "Standard_B1s"
}

variable "admin_username" {
  description = "Admin username for the VM. Cannot be 'admin', 'root', or 'administrator' (Azure blocks these)."
  type        = string
  default     = "zemation"
}

variable "ssh_public_key_path" {
  description = "Path to your SSH public key file. Used for VM authentication — no passwords."
  type        = string
  default     = "~/.ssh/id_rsa.pub"
}

variable "sysinfo_version" {
  description = "Version of the sysinfo binary to install via cloud-init."
  type        = string
  default     = "v1.2.0"
}
