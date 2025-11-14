variable "resource_group_name" {
  description = "Resource group name (for consistency; not directly used)"
  type        = string
}

variable "location" {
  description = "Azure region (for consistency; not directly used)"
  type        = string
}

variable "apim_resource_group_name" {
  description = "Resource group name of the existing API Management instance"
  type        = string
}

variable "apim_name" {
  description = "Name of the existing API Management instance"
  type        = string
}

variable "backend_name" {
  description = "Name of the APIM backend for the MCP server"
  type        = string
  default     = "ms-learn-backend"
}

variable "backend_description" {
  description = "Description for the MCP backend"
  type        = string
  default     = "MS Learn MCP backend"
}

variable "backend_url" {
  description = "Base URL of the MCP server (backend)"
  type        = string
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

variable "apim_logger_id" {
  description = "Logger resource ID to attach diagnostics (optional)"
  type        = string
  default     = ""
}

variable "policy_file_path" {
  description = "Path to the API policy XML file"
  type        = string
  # Default is empty; root module can pass an absolute path if desired.
  default = ""
}
