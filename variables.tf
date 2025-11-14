# Variables for Azure API Management Private Setup

variable "location" {
  description = "The Azure region where resources will be deployed"
  type        = string
  default     = "West Europe"
}

variable "environment" {
  description = "Environment name (dev, test, prod)"
  type        = string
  default     = "dev"
}

variable "project_name" {
  description = "Project name used for naming resources"
  type        = string
  default     = "apim"
}

variable "company_name" {
  description = "Company name used for naming resources"
  type        = string
  default     = "mycompany"
}

# API Management Configuration
variable "apim_publisher_name" {
  description = "The name of the publisher/organization for API Management"
  type        = string
  default     = "MyCompany"
}

variable "apim_publisher_email" {
  description = "The email address of the publisher for API Management"
  type        = string
  default     = "admin@mycompany.com"
}

variable "apim_sku_name" {
  description = "The SKU name for API Management (StandardV2_1 for Standard v2 tier)"
  type        = string
  default     = "StandardV2_1"

  validation {
    condition = contains([
      "StandardV2_1", "StandardV2_2", "StandardV2_4", "StandardV2_8"
    ], var.apim_sku_name)
    error_message = "The apim_sku_name must be a valid Standard v2 SKU (StandardV2_1, StandardV2_2, StandardV2_4, or StandardV2_8)."
  }
}

variable "apim_virtual_network_type" {
  description = "Deprecated for Standard v2; APIM v2 does not support VNet injection. Leave as 'None'."
  type        = string
  default     = "None"

  validation {
    condition     = contains(["None", "Internal", "External"], var.apim_virtual_network_type)
    error_message = "apim_virtual_network_type must be one of 'None', 'Internal', or 'External'. For Standard v2 use 'None'."
  }
}

# Network Configuration
variable "vnet_address_space" {
  description = "Address space for the virtual network"
  type        = list(string)
  default     = ["10.0.0.0/16"]
}

variable "apim_subnet_address_prefix" {
  description = "Address prefix for the API Management subnet"
  type        = string
  default     = "10.0.1.0/24"
}

variable "private_endpoint_subnet_address_prefix" {
  description = "Address prefix for the private endpoint subnet"
  type        = string
  default     = "10.0.2.0/24"
}

variable "vm_subnet_address_prefix" {
  description = "Address prefix for the VM subnet (for testing/management)"
  type        = string
  default     = "10.0.3.0/24"
}

# Security Configuration
variable "allowed_source_ip_ranges" {
  description = "List of IP ranges allowed to access the API Management gateway"
  type        = list(string)
  default     = ["0.0.0.0/0"] # Restrict this to your organization's IP ranges
}

# Private DNS Configuration
variable "enable_private_dns_zone" {
  description = "Whether to create and configure private DNS zones"
  type        = bool
  default     = true
}

# Tags
variable "tags" {
  description = "A map of tags to assign to resources"
  type        = map(string)
  default = {
    Environment = "dev"
    Project     = "API Management"
    Owner       = "MyCompany"
    ManagedBy   = "Terraform"
  }
}

# Azure authentication (optional)
# If not set, the provider will try Azure CLI or environment variables.
variable "subscription_id" {
  description = "Azure Subscription ID to deploy into (optional if using Azure CLI with a default subscription)."
  type        = string
  default     = null
}

variable "tenant_id" {
  description = "Azure Tenant (Entra ID) ID (optional if using Azure CLI)."
  type        = string
  default     = null
}

# FinOps AI Foundry / Inference API (passed through to module)
variable "ai_services_config" {
  description = "Configuration for AI Foundry AIServices accounts and endpoints"
  type = list(object({
    name     = string
    location = string
    priority = optional(number)
    weight   = optional(number)
  }))
  default = []
}

variable "models_config" {
  description = "Model deployments configuration for AIServices accounts"
  type = list(object({
    aiservice = string # matches ai_services_config.name
    name      = string
    sku       = string
    capacity  = number
    publisher = string
    version   = string
  }))
  default = []
}

variable "foundry_project_name" {
  description = "AI Foundry project name"
  type        = string
  default     = "default"
}

variable "inference_api_type" {
  description = "Inference API type: AzureOpenAI | AzureAI | OpenAI"
  type        = string
  default     = "AzureOpenAI"
}

variable "inference_api_path" {
  description = "Path segment for the inference API in APIM"
  type        = string
  default     = "inference"
}

variable "inference_api_version" {
  description = "API version to pass to the backend (e.g. 2025-03-01-preview)"
  type        = string
  default     = "2025-03-01-preview"
}

variable "configure_circuit_breaker" {
  description = "Whether to configure a circuit breaker on APIM backends"
  type        = bool
  default     = false
}

variable "apim_logger_id" {
  description = "Optional APIM Logger resourceId to attach API diagnostics (Azure Monitor)"
  type        = string
  default     = ""
}

# APIM catalog (products, subscriptions)
variable "apim_products" {
  description = "APIM products to create with rate limiting (tokens per minute)"
  type = list(object({
    name         = string
    display_name = string
    tpm          = number
  }))
  default = []
}

variable "apim_subscriptions" {
  description = "APIM subscriptions to create and assign to products"
  type = list(object({
    name         = string
    display_name = string
    product      = string
  }))
  default = []
}

variable "apim_link_api_id" {
  description = "Optional ARM ID of existing API to link to each product; leave empty to skip linking"
  type        = string
  default     = ""
}

# FinOps Framework Configuration
variable "workbooks_enabled" {
  description = "Whether to create Azure Monitor workbooks for cost analysis and insights"
  type        = bool
  default     = true
}

variable "alerts_enabled" {
  description = "Whether to create scheduled query alerts and action group for subscription management"
  type        = bool
  default     = true
}

# ==========================
# MCP (Microsoft Learn) API
# ==========================
variable "mcp_enable" {
  description = "Enable deployment of the Microsoft Learn MCP API in APIM"
  type        = bool
  default     = false
}

variable "mcp_backend_name" {
  description = "Name of the APIM backend for the MCP server"
  type        = string
  default     = "ms-learn-backend"
}

variable "mcp_backend_description" {
  description = "Description for the MCP backend"
  type        = string
  default     = "MS Learn MCP backend"
}

variable "mcp_backend_url" {
  description = "Base URL of the MCP server (backend). Required when mcp_enable is true."
  type        = string
  default     = ""
}

variable "mcp_api_name" {
  description = "Name of the MCP API in APIM"
  type        = string
  default     = "ms-learn-mcp"
}

variable "mcp_api_display_name" {
  description = "Display name of the MCP API"
  type        = string
  default     = "Microsoft Learn MCP"
}

variable "mcp_api_description" {
  description = "Description of the MCP API"
  type        = string
  default     = "Microsoft Learn MCP Server"
}

variable "mcp_api_path" {
  description = "Path segment for the MCP API"
  type        = string
  default     = "ms-learn-mcp"
}

variable "mcp_policy_file_path" {
  description = "Path to the API policy XML file to apply to the MCP API"
  type        = string
  default     = ""
}