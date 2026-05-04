# terraform/aks.tf

# ── Azure Container Registry (ACR) ──────────────────────
resource "azurerm_container_registry" "acr" {
  name                = "acrfluxaks"
  resource_group_name = azurerm_resource_group.fluxaks.name
  location            = azurerm_resource_group.fluxaks.location
  sku                 = "Basic"
  admin_enabled       = true
}

# ── Cluster AKS ─────────────────────────────────────────
resource "azurerm_kubernetes_cluster" "aks" {
  name                = "aks-fluxaks"
  resource_group_name = azurerm_resource_group.fluxaks.name
  location            = azurerm_resource_group.fluxaks.location
  dns_prefix          = "fluxaks"

  default_node_pool {
    name       = "default"
    node_count = 2
    vm_size    = "Standard_B2s"
  }

  identity {
    type = "SystemAssigned"
  }

  network_profile {
    network_plugin    = "azure"
    load_balancer_sku = "standard"
  }

  tags = {
    Environment = "dev"
    Project     = "fluxaks"
  }
}

# ── Attacher ACR à AKS (Managed Identity) ───────────────
resource "azurerm_role_assignment" "aks_acr_pull" {
  principal_id                     = azurerm_kubernetes_cluster.aks.kubelet_identity[0].object_id
  role_definition_name             = "AcrPull"
  scope                            = azurerm_container_registry.acr.id
  skip_service_principal_aad_check = true
}

# ── Subnet dédié AKS ────────────────────────────────────
resource "azurerm_subnet" "aks_subnet" {
  name                 = "subnet-aks"
  resource_group_name  = azurerm_resource_group.fluxaks.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.0.2.0/24"]
}