# Random suffix for unique resource names
resource "random_string" "suffix" {
  length  = 8
  upper   = false
  special = false
}

# FinOps Framework module (reuses existing APIM, does not create a new one)
module "finops_framework" {
  source                   = "./finops-framework/terraform"
  resource_group_name      = azurerm_resource_group.main.name
  location                 = azurerm_resource_group.main.location
  apim_resource_group_name = azurerm_resource_group.main.name
  apim_name                = azurerm_api_management.main.name

  # AI Foundry / Inference API configuration
  ai_services_config        = var.ai_services_config
  models_config             = var.models_config
  foundry_project_name      = var.foundry_project_name
  inference_api_type        = var.inference_api_type
  inference_api_path        = var.inference_api_path
  inference_api_version     = var.inference_api_version
  configure_circuit_breaker = var.configure_circuit_breaker
  apim_logger_id            = var.apim_logger_id

  # APIM Products and Subscriptions
  apim_products      = var.apim_products
  apim_subscriptions = var.apim_subscriptions
  apim_link_api_id   = var.apim_link_api_id

  # Monitoring and Alerting
  workbooks_enabled = var.workbooks_enabled
  alerts_enabled    = var.alerts_enabled
}

# Microsoft Learn MCP API (optional)
module "mcp_ms_learn" {
  count  = var.mcp_enable ? 1 : 0
  source = "./mcp-from-api/terraform"

  resource_group_name      = azurerm_resource_group.main.name
  location                 = azurerm_resource_group.main.location
  apim_resource_group_name = azurerm_resource_group.main.name
  apim_name                = azurerm_api_management.main.name

  backend_name        = var.mcp_backend_name
  backend_description = var.mcp_backend_description
  backend_url         = var.mcp_backend_url

  mcp_api_name         = var.mcp_api_name
  mcp_api_display_name = var.mcp_api_display_name
  mcp_api_description  = var.mcp_api_description
  mcp_api_path         = var.mcp_api_path

  apim_logger_id   = var.apim_logger_id
  policy_file_path = var.mcp_policy_file_path != "" ? var.mcp_policy_file_path : abspath("${path.module}/mcp-from-api/src/ms-learn/mcp-server/policy.xml")
}

# Local values for consistent naming
locals {
  name_prefix = "${var.company_name}-${var.project_name}-${var.environment}"
  name_suffix = random_string.suffix.result

  common_tags = merge(var.tags, {
    Environment = var.environment
    Project     = var.project_name
    Location    = var.location
  })
}

# Resource Group
resource "azurerm_resource_group" "main" {
  name     = "rg-${local.name_prefix}-${local.name_suffix}"
  location = var.location
  tags     = local.common_tags
}

# Virtual Network
resource "azurerm_virtual_network" "main" {
  name                = "vnet-${local.name_prefix}-${local.name_suffix}"
  address_space       = var.vnet_address_space
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  tags                = local.common_tags
}

# API Management Subnet
resource "azurerm_subnet" "apim" {
  name                 = "snet-apim-${local.name_suffix}"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = [var.apim_subnet_address_prefix]

  # Required for API Management
  service_endpoints = ["Microsoft.Storage", "Microsoft.Sql", "Microsoft.EventHub"]

  # Required for Standard v2 VNet integration
  delegation {
    name = "apim-delegation"
    service_delegation {
      name = "Microsoft.Web/serverFarms"
      actions = [
        "Microsoft.Network/virtualNetworks/subnets/action"
      ]
    }
  }
}

# Private Endpoint Subnet
resource "azurerm_subnet" "private_endpoints" {
  name                 = "snet-pe-${local.name_suffix}"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = [var.private_endpoint_subnet_address_prefix]
}

# VM Subnet (for testing/management)
resource "azurerm_subnet" "vm" {
  name                 = "snet-vm-${local.name_suffix}"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = [var.vm_subnet_address_prefix]
}

# Network Security Group for APIM subnet
resource "azurerm_network_security_group" "apim" {
  name                = "nsg-apim-${local.name_suffix}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  tags                = local.common_tags

  # Required for APIM control plane communication
  security_rule {
    name                       = "AllowAPIMControlPlane"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "3443"
    source_address_prefix      = "ApiManagement"
    destination_address_prefix = "VirtualNetwork"
  }

  # Allow Azure Load Balancer health probes
  security_rule {
    name                       = "AllowAzureLoadBalancer"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "AzureLoadBalancer"
    destination_address_prefix = "*"
  }

  # Allow outbound to Azure Storage (for diagnostics)
  security_rule {
    name                       = "AllowStorageOutbound"
    priority                   = 100
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "VirtualNetwork"
    destination_address_prefix = "Storage"
  }

  # Allow outbound to SQL (for built-in caching)
  security_rule {
    name                       = "AllowSQLOutbound"
    priority                   = 110
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "1433"
    source_address_prefix      = "VirtualNetwork"
    destination_address_prefix = "Sql"
  }

  # Allow outbound to Azure Key Vault
  security_rule {
    name                       = "AllowKeyVaultOutbound"
    priority                   = 120
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "VirtualNetwork"
    destination_address_prefix = "AzureKeyVault"
  }

  # Allow outbound to Azure Monitor
  security_rule {
    name                       = "AllowMonitorOutbound"
    priority                   = 130
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_ranges    = ["443", "1886"]
    source_address_prefix      = "VirtualNetwork"
    destination_address_prefix = "AzureMonitor"
  }

  # Allow outbound to Internet (for backend APIs)
  security_rule {
    name                       = "AllowInternetOutbound"
    priority                   = 200
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "VirtualNetwork"
    destination_address_prefix = "Internet"
  }
}

# Associate NSG with APIM subnet
resource "azurerm_subnet_network_security_group_association" "apim" {
  subnet_id                 = azurerm_subnet.apim.id
  network_security_group_id = azurerm_network_security_group.apim.id
}

# Network Security Group for Private Endpoints
resource "azurerm_network_security_group" "private_endpoints" {
  name                = "nsg-pe-${local.name_suffix}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  tags                = local.common_tags

  # Allow HTTPS from VNet
  security_rule {
    name                       = "AllowHTTPSFromAllowedRanges"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefixes    = var.allowed_source_ip_ranges
    destination_address_prefix = "*"
  }
}

# Associate NSG with Private Endpoints subnet
resource "azurerm_subnet_network_security_group_association" "private_endpoints" {
  subnet_id                 = azurerm_subnet.private_endpoints.id
  network_security_group_id = azurerm_network_security_group.private_endpoints.id
}

# API Management Instance (Standard v2 with VNet integration)
resource "azurerm_api_management" "main" {
  name                = "apim-${local.name_prefix}-${local.name_suffix}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  publisher_name      = var.apim_publisher_name
  publisher_email     = var.apim_publisher_email

  sku_name = "StandardV2_1"

  identity {
    type = "SystemAssigned"
  }

  # VNet integration for Standard v2
  virtual_network_type = "External"
  virtual_network_configuration {
    subnet_id = azurerm_subnet.apim.id
  }

  public_network_access_enabled = true

  tags = local.common_tags

  depends_on = [
    azurerm_subnet.apim,
    azurerm_subnet_network_security_group_association.apim
  ]
}

# Private DNS Zone for API Management
resource "azurerm_private_dns_zone" "apim" {
  count               = var.enable_private_dns_zone ? 1 : 0
  name                = "privatelink.azure-api.net"
  resource_group_name = azurerm_resource_group.main.name
  tags                = local.common_tags
}

# Link Private DNS Zone to VNet
resource "azurerm_private_dns_zone_virtual_network_link" "apim" {
  count                 = var.enable_private_dns_zone ? 1 : 0
  name                  = "link-${local.name_suffix}"
  resource_group_name   = azurerm_resource_group.main.name
  private_dns_zone_name = azurerm_private_dns_zone.apim[0].name
  virtual_network_id    = azurerm_virtual_network.main.id
  registration_enabled  = false
  tags                  = local.common_tags
}

# Private Endpoint for API Management (Gateway)
resource "azurerm_private_endpoint" "apim_gateway" {
  name                = "pe-apim-gateway-${local.name_suffix}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  subnet_id           = azurerm_subnet.private_endpoints.id
  tags                = local.common_tags

  private_service_connection {
    name                           = "psc-apim-gateway-${local.name_suffix}"
    private_connection_resource_id = azurerm_api_management.main.id
    subresource_names              = ["Gateway"]
    is_manual_connection           = false
  }

  dynamic "private_dns_zone_group" {
    for_each = var.enable_private_dns_zone ? [1] : []
    content {
      name                 = "apim-gateway-dns-${local.name_suffix}"
      private_dns_zone_ids = [azurerm_private_dns_zone.apim[0].id]
    }
  }
}

