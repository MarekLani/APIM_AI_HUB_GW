# Output values for Azure API Management Private Setup

output "resource_group_name" {
  description = "Name of the resource group"
  value       = azurerm_resource_group.main.name
}

output "resource_group_location" {
  description = "Location of the resource group"
  value       = azurerm_resource_group.main.location
}

output "virtual_network_name" {
  description = "Name of the virtual network"
  value       = azurerm_virtual_network.main.name
}

output "virtual_network_id" {
  description = "ID of the virtual network"
  value       = azurerm_virtual_network.main.id
}

output "apim_name" {
  description = "Name of the API Management instance"
  value       = azurerm_api_management.main.name
}

output "apim_id" {
  description = "ID of the API Management instance"
  value       = azurerm_api_management.main.id
}

output "apim_gateway_url" {
  description = "Gateway URL of the API Management instance"
  value       = azurerm_api_management.main.gateway_url
}

// Developer portal and management API are not exposed in this Standard v2 private setup

output "apim_private_ip_addresses" {
  description = "Private IP addresses of the API Management instance"
  value       = azurerm_api_management.main.private_ip_addresses
}

output "apim_public_ip_addresses" {
  description = "Public IP addresses of the API Management instance (should be empty for private setup)"
  value       = azurerm_api_management.main.public_ip_addresses
}

output "apim_principal_id" {
  description = "Principal ID of the system-assigned managed identity"
  value       = azurerm_api_management.main.identity[0].principal_id
}

output "private_dns_zone_name" {
  description = "Name of the private DNS zone"
  value       = var.enable_private_dns_zone ? azurerm_private_dns_zone.apim[0].name : null
}

output "apim_subnet_id" {
  description = "ID of the API Management subnet"
  value       = azurerm_subnet.apim.id
}

output "private_endpoint_subnet_id" {
  description = "ID of the private endpoint subnet"
  value       = azurerm_subnet.private_endpoints.id
}

output "vm_subnet_id" {
  description = "ID of the VM subnet"
  value       = azurerm_subnet.vm.id
}

# Connection information for accessing the private API Management
output "connection_info" {
  description = "Connection information for accessing the private API Management"
  value = {
    gateway_url           = azurerm_api_management.main.gateway_url
    private_ip            = try(length(azurerm_api_management.main.private_ip_addresses) > 0 ? azurerm_api_management.main.private_ip_addresses[0] : null, null)
    private_dns_zone      = var.enable_private_dns_zone ? azurerm_private_dns_zone.apim[0].name : null
    internal_gateway_fqdn = "${azurerm_api_management.main.name}.azure-api.net"
  }
}

# Azure Portal links
output "azure_portal_links" {
  description = "Links to Azure Portal for the deployed resources"
  value = {
    resource_group  = "https://portal.azure.com/#@/resource/subscriptions/${data.azurerm_client_config.current.subscription_id}/resourceGroups/${azurerm_resource_group.main.name}"
    api_management  = "https://portal.azure.com/#@/resource${azurerm_api_management.main.id}"
    virtual_network = "https://portal.azure.com/#@/resource${azurerm_virtual_network.main.id}"
  }
}

# FinOps DCR and APIM subscriptions outputs from module
output "pricing_dcr_immutable_id" {
  value       = try(module.finops_framework.pricing_dcr_immutable_id, null)
  description = "Immutable ID of the Pricing DCR"
}

output "pricing_dcr_stream" {
  value       = try(module.finops_framework.pricing_dcr_stream, null)
  description = "Stream name for Pricing DCR"
}

output "pricing_dcr_endpoint" {
  value       = try(module.finops_framework.pricing_dcr_endpoint, null)
  description = "Ingestion endpoint for Pricing DCR (region endpoint)"
}

output "subscription_quota_dcr_immutable_id" {
  value       = try(module.finops_framework.subscription_quota_dcr_immutable_id, null)
  description = "Immutable ID of the Subscription Quota DCR"
}

output "subscription_quota_dcr_stream" {
  value       = try(module.finops_framework.subscription_quota_dcr_stream, null)
  description = "Stream name for Subscription Quota DCR"
}

output "subscription_quota_dcr_endpoint" {
  value       = try(module.finops_framework.subscription_quota_dcr_endpoint, null)
  description = "Ingestion endpoint for Subscription Quota DCR (region endpoint)"
}

output "apim_subscriptions_info" {
  value       = try(module.finops_framework.apim_subscriptions_info, [])
  description = "List of APIM subscriptions created with their primary keys"
  sensitive   = true
}

# MCP API outputs
output "mcp_api_id" {
  value       = try(module.mcp_ms_learn[0].mcp_api_id, null)
  description = "ID of the MCP API"
}

output "mcp_backend_id" {
  value       = try(module.mcp_ms_learn[0].mcp_backend_id, null)
  description = "ID of the MCP backend"
}

# Data source for current client config
data "azurerm_client_config" "current" {}