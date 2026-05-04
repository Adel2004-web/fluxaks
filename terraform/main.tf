# terraform/main.tf

terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }
}

provider "azurerm" {
  features {}
  # subscription_id sera ajouté quand Azure est prêt
}

# ── Resource Group ──────────────────────────────────────
resource "azurerm_resource_group" "fluxaks" {
  name     = "rg-fluxaks"
  location = "West Europe"
}

# ── Virtual Network ─────────────────────────────────────
resource "azurerm_virtual_network" "vnet" {
  name                = "vnet-fluxaks"
  resource_group_name = azurerm_resource_group.fluxaks.name
  location            = azurerm_resource_group.fluxaks.location
  address_space       = ["10.0.0.0/16"]
}

# ── Subnet ──────────────────────────────────────────────
resource "azurerm_subnet" "subnet" {
  name                 = "subnet-vms"
  resource_group_name  = azurerm_resource_group.fluxaks.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.0.1.0/24"]
}