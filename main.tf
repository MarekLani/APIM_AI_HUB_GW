# Random suffix for unique resource names
resource "random_string" "suffix" {
  length  = 8
  upper   = false
  special = false
}

# FinOps Framework module (reuses existing APIM, does not create a new one)
module "finops_framework" {
  source                  = "./finops-framework/terraform"
  resource_group_name     = azurerm_resource_group.main.name
  location                = azurerm_resource_group.main.location
  apim_resource_group_name = azurerm_resource_group.main.name
  apim_name               = azurerm_api_management.main.name

  # AI Foundry / Inference API configuration (optional)
  ai_services_config      = var.ai_services_config
  models_config           = var.models_config
  foundry_project_name    = var.foundry_project_name
  inference_api_type      = var.inference_api_type
  inference_api_path      = var.inference_api_path
  inference_api_version   = var.inference_api_version
  configure_circuit_breaker = var.configure_circuit_breaker
  apim_logger_id          = var.apim_logger_id

  # Optional: define products to create in APIM
  apim_products           = var.apim_products
  apim_subscriptions      = var.apim_subscriptions

  # Optional: link an existing API to each product
  # apim_link_api_id = "/subscriptions/<sub>/resourceGroups/<rg>/providers/Microsoft.ApiManagement/service/<apim>/apis/<apiName>"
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


// Association for APIM subnet removed because APIM is accessed via Private Endpoints, not VNet injection.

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

# API Management Instance
resource "azurerm_api_management" "main" {
  name                = "apim-${local.name_prefix}-${local.name_suffix}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  publisher_name      = var.apim_publisher_name
  publisher_email     = var.apim_publisher_email
  sku_name            = var.apim_sku_name
  tags                = local.common_tags

  # Standard v2 does not support VNet injection (Internal/External). Access is via Private Endpoints.

  # Identity for secure access to other Azure services
  identity {
    type = "SystemAssigned"
  }

  # Security configuration - using modern TLS settings
  security {
    tls_ecdhe_ecdsa_with_aes128_cbc_sha_ciphers_enabled = false
    tls_ecdhe_ecdsa_with_aes256_cbc_sha_ciphers_enabled = false
    tls_ecdhe_rsa_with_aes128_cbc_sha_ciphers_enabled   = false
    tls_ecdhe_rsa_with_aes256_cbc_sha_ciphers_enabled   = false
    tls_rsa_with_aes128_cbc_sha256_ciphers_enabled      = false
    tls_rsa_with_aes128_cbc_sha_ciphers_enabled         = false
    tls_rsa_with_aes256_cbc_sha256_ciphers_enabled      = false
    tls_rsa_with_aes256_cbc_sha_ciphers_enabled         = false
    
    triple_des_ciphers_enabled = false
  }

  # Standard v2 limitation: Public network access cannot be disabled at service creation
  # and non-gateway surfaces don't support Private Endpoints. Keep public enabled to satisfy
  # platform requirements; the gateway remains private via PE, and we won't use the portal.
  public_network_access_enabled = true

  # No explicit dependency on NSG association; APIM is accessed via Private Endpoints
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

