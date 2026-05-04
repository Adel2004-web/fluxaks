# terraform/vault-vm.tf

# ── IP Publique Vault ────────────────────────────────────
resource "azurerm_public_ip" "vault_ip" {
  name                = "pip-vault"
  resource_group_name = azurerm_resource_group.fluxaks.name
  location            = azurerm_resource_group.fluxaks.location
  allocation_method   = "Static"
}

# ── NSG Vault ────────────────────────────────────────────
resource "azurerm_network_security_group" "vault_nsg" {
  name                = "nsg-vault"
  resource_group_name = azurerm_resource_group.fluxaks.name
  location            = azurerm_resource_group.fluxaks.location

  security_rule {
    name                       = "SSH"
    priority                   = 1001
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "Vault"
    priority                   = 1002
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "8200"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

# ── NIC Vault ────────────────────────────────────────────
resource "azurerm_network_interface" "vault_nic" {
  name                = "nic-vault"
  resource_group_name = azurerm_resource_group.fluxaks.name
  location            = azurerm_resource_group.fluxaks.location

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.subnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.vault_ip.id
  }
}

resource "azurerm_network_interface_security_group_association" "vault_nsg_assoc" {
  network_interface_id      = azurerm_network_interface.vault_nic.id
  network_security_group_id = azurerm_network_security_group.vault_nsg.id
}

# ── VM Vault ─────────────────────────────────────────────
resource "azurerm_linux_virtual_machine" "vault" {
  name                = "vm-vault"
  resource_group_name = azurerm_resource_group.fluxaks.name
  location            = azurerm_resource_group.fluxaks.location
  size                = "Standard_B1s"
  admin_username      = var.admin_username
  admin_password      = var.admin_password
  disable_password_authentication = false

  network_interface_ids = [
    azurerm_network_interface.vault_nic.id
  ]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
    disk_size_gb         = 30
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  # Script d'installation automatique de Vault
  custom_data = base64encode(<<-EOF
    #!/bin/bash
    apt-get update -y
    apt-get install -y wget gpg
    wget -O- https://apt.releases.hashicorp.com/gpg | gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
    echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | tee /etc/apt/sources.list.d/hashicorp.list
    apt-get update -y
    apt-get install -y vault
    systemctl enable vault
  EOF
  )
}

# ── Output IP Vault ──────────────────────────────────────
output "vault_public_ip" {
  value = azurerm_public_ip.vault_ip.ip_address
}