variable "resource_group_name" {
  type        = string
  description = "Resource group for FinOps resources"
}

variable "location" {
  type        = string
  description = "Azure location for FinOps resources"
}

variable "apim_resource_group_name" {
  type        = string
  description = "Resource group name of existing API Management"
}

variable "apim_name" {
  type        = string
  description = "Existing API Management service name"
}

variable "apim_products" {
  description = "APIM products to create"
  type = list(object({
    name         = string
    display_name = string
    tpm          = number
  }))
  default = []
}

variable "apim_link_api_id" {
  description = "Optional ARM ID of existing API to link to each product; leave empty to skip linking"
  type        = string
  default     = ""
}

variable "apim_subscriptions" {
  description = "APIM subscriptions to create and assign to products"
  type = list(object({
    name         = string
    display_name = string
    product      = string
    # Optional future fields (ignored for now): user_id, state
  }))
  default = []
}

variable "workbooks_enabled" {
  type        = bool
  default     = true
  description = "Whether to create Azure Monitor workbooks"
}

variable "alerts_enabled" {
  type        = bool
  default     = true
  description = "Whether to create scheduled query alerts and action group"
}

# AI Foundry / Inference API inputs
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
  description = "Model deployments configuration"
  type = list(object({
    aiservice = string   # matches ai_services_config.name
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
