# terraform/gitlab-vm.tf

# ── IP Publique GitLab ───────────────────────────────────
resource "azurerm_public_ip" "gitlab_ip" {
  name                = "pip-gitlab"
  resource_group_name = azurerm_resource_group.fluxaks.name
  location            = azurerm_resource_group.fluxaks.location
  allocation_method   = "Static"
}

# ── Network Security Group GitLab ────────────────────────
resource "azurerm_network_security_group" "gitlab_nsg" {
  name                = "nsg-gitlab"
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
    name                       = "HTTP"
    priority                   = 1002
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "HTTPS"
    priority                   = 1003
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

# ── Network Interface GitLab ─────────────────────────────
resource "azurerm_network_interface" "gitlab_nic" {
  name                = "nic-gitlab"
  resource_group_name = azurerm_resource_group.fluxaks.name
  location            = azurerm_resource_group.fluxaks.location

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.subnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.gitlab_ip.id
  }
}

# ── Associer NSG à la NIC ────────────────────────────────
resource "azurerm_network_interface_security_group_association" "gitlab_nsg_assoc" {
  network_interface_id      = azurerm_network_interface.gitlab_nic.id
  network_security_group_id = azurerm_network_security_group.gitlab_nsg.id
}

# ── VM GitLab ────────────────────────────────────────────
resource "azurerm_linux_virtual_machine" "gitlab" {
  name                = "vm-gitlab"
  resource_group_name = azurerm_resource_group.fluxaks.name
  location            = azurerm_resource_group.fluxaks.location
  size                = "Standard_B2s"
  admin_username      = var.admin_username
  admin_password      = var.admin_password
  disable_password_authentication = false

  network_interface_ids = [
    azurerm_network_interface.gitlab_nic.id
  ]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
    disk_size_gb         = 50
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  # Script d'installation automatique de GitLab CE
  custom_data = base64encode(<<-EOF
    #!/bin/bash
    apt-get update -y
    apt-get install -y curl openssh-server ca-certificates tzdata perl
    curl https://packages.gitlab.com/install/repositories/gitlab/gitlab-ce/script.deb.sh | bash
    EXTERNAL_URL="http://$(curl -s ifconfig.me)" apt-get install -y gitlab-ce
  EOF
  )
}

# ── Output IP GitLab ─────────────────────────────────────
output "gitlab_public_ip" {
  value = azurerm_public_ip.gitlab_ip.ip_address
}