output "mcp_api_id" {
  description = "Resource ID of the MCP API"
  value       = azapi_resource.mcp_api.id
}

output "mcp_api_name" {
  description = "Name of the MCP API"
  value       = azapi_resource.mcp_api.name
}

output "mcp_backend_id" {
  description = "Resource ID of the MCP backend"
  value       = azapi_resource.backend.id
}
