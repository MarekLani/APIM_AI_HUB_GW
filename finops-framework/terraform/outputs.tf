output "pricing_dcr_immutable_id" {
  description = "Immutable ID of the Pricing DCR"
  value       = try(azapi_resource.pricing_dcr.output.properties.immutableId, null)
}

output "pricing_dcr_stream" {
  description = "Stream name for Pricing DCR"
  value       = "Custom-Json-PRICING_CL"
}

output "pricing_dcr_endpoint" {
  description = "Ingestion endpoint for Pricing DCR (DCR-specific endpoint)"
  value       = try(azapi_resource.pricing_dcr.output.properties.endpoints.logsIngestion, null)
}

output "subscription_quota_dcr_immutable_id" {
  description = "Immutable ID of the Subscription Quota DCR"
  value       = try(azapi_resource.quota_dcr.output.properties.immutableId, null)
}

output "subscription_quota_dcr_stream" {
  description = "Stream name for Subscription Quota DCR"
  value       = "Custom-Json-SUBSCRIPTION_QUOTA_CL"
}

output "subscription_quota_dcr_endpoint" {
  description = "Ingestion endpoint for Subscription Quota DCR (DCR-specific endpoint)"
  value       = try(azapi_resource.quota_dcr.output.properties.endpoints.logsIngestion, null)
}

output "apim_subscriptions_info" {
  description = "List of APIM subscriptions created with their primary keys"
  value = [for s in azurerm_api_management_subscription.sub : {
    name = s.subscription_id
    key  = s.primary_key
  }]
  sensitive = true
}