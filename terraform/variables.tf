# terraform/variables.tf

variable "location" {
  description = "Région Azure"
  default     = "West Europe"
}

variable "admin_username" {
  description = "Nom utilisateur admin des VMs"
  default     = "azureuser"
}

variable "admin_password" {
  description = "Mot de passe admin des VMs"
  sensitive   = true
}