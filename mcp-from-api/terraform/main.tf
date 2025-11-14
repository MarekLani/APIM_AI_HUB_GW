terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.0"
    }
    azapi = {
      source  = "azure/azapi"
      version = ">= 1.12"
    }
  }
}

data "azurerm_api_management" "existing" {
  name                = var.apim_name
  resource_group_name = var.apim_resource_group_name
}

# APIM Backend for MCP server
resource "azapi_resource" "backend" {
  type      = "Microsoft.ApiManagement/service/backends@2024-06-01-preview"
  name      = var.backend_name
  parent_id = data.azurerm_api_management.existing.id

  body = {
    properties = {
      description = var.backend_description
      url         = var.backend_url
      protocol    = "http"
    }
  }

  schema_validation_enabled = false
}

# APIM API of type MCP
resource "azapi_resource" "mcp_api" {
  type      = "Microsoft.ApiManagement/service/apis@2024-06-01-preview"
  name      = var.mcp_api_name
  parent_id = data.azurerm_api_management.existing.id

  body = {
    properties = {
      type                 = "mcp"
      displayName          = var.mcp_api_display_name
      description          = var.mcp_api_description
      subscriptionRequired = false
      path                 = var.mcp_api_path
      protocols            = ["https"]
      backendId            = azapi_resource.backend.name
      # Keep the same property naming as in Bicep file
      mcpPropperties = {
        transportType = "streamable"
      }
    }
  }

  schema_validation_enabled = false
  depends_on                = [azapi_resource.backend]
}

# Diagnostics (Application Insights / Azure Monitor) - optional
resource "azapi_resource" "api_diagnostics" {
  count     = length(var.apim_logger_id) > 0 ? 1 : 0
  type      = "Microsoft.ApiManagement/service/apis/diagnostics@2024-06-01-preview"
  name      = "azuremonitor"
  parent_id = azapi_resource.mcp_api.id

  body = {
    properties = {
      alwaysLog               = "allErrors"
      httpCorrelationProtocol = "W3C"
      logClientIp             = true
      loggerId                = var.apim_logger_id
      metrics                 = true
      verbosity               = "verbose"
      sampling                = { samplingType = "fixed", percentage = 100 }
    }
  }
}

# API Policy from XML file
resource "azurerm_api_management_api_policy" "mcp" {
  count               = var.policy_file_path == "" ? 0 : 1
  resource_group_name = var.apim_resource_group_name
  api_management_name = var.apim_name
  api_name            = azapi_resource.mcp_api.name
  xml_content         = file(var.policy_file_path)
}
