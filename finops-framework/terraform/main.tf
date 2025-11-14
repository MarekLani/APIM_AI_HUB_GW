terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.1"
    }
    azapi = {
      source  = "azure/azapi"
      version = ">= 1.12"
    }
  }
}

data "azurerm_resource_group" "rg" {
  name = var.resource_group_name
}
locals {
  suffix        = substr(replace(random_string.suffix.result, "-", ""), 0, 8)
  products_map  = { for p in var.apim_products : p.name => p }
  endpoint_path = var.inference_api_type == "AzureOpenAI" ? "openai" : (var.inference_api_type == "AzureAI" ? "models" : "")
  backend_id    = length(var.ai_services_config) > 1 ? "inference-backend-pool" : (length(var.ai_services_config) > 0 ? var.ai_services_config[0].name : "")
}

resource "random_string" "suffix" {
  length  = 8
  special = false
  upper   = false
}

# Existing APIM (do not create)
data "azurerm_api_management" "existing" {
  name                = var.apim_name
  resource_group_name = var.apim_resource_group_name
}

# Send APIM logs and metrics to Log Analytics so KQL tables exist/populate
resource "azurerm_monitor_diagnostic_setting" "apim" {
  name                           = "apimToLogAnalytics"
  target_resource_id             = data.azurerm_api_management.existing.id
  log_analytics_workspace_id     = azurerm_log_analytics_workspace.finops.id
  log_analytics_destination_type = "Dedicated"
  enabled_log {
    category_group = "AllLogs"
  }
  metric {
    category = "AllMetrics"
  }
}

# Log Analytics Workspace
resource "azurerm_log_analytics_workspace" "finops" {
  name                = "workspace-${local.suffix}"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "PerGB2018"
  retention_in_days   = 90
}

# Application Insights (workspace-based)
resource "azurerm_application_insights" "finops" {
  name                = "insights-${local.suffix}"
  location            = var.location
  resource_group_name = var.resource_group_name
  application_type    = "web"
  workspace_id        = azurerm_log_analytics_workspace.finops.id
  sampling_percentage = 0
}

# API Management Logger for Application Insights
resource "azurerm_api_management_logger" "appinsights" {
  name                = "appinsights-logger"
  api_management_name = var.apim_name
  resource_group_name = var.apim_resource_group_name
  resource_id         = azurerm_application_insights.finops.id

  application_insights {
    instrumentation_key = azurerm_application_insights.finops.instrumentation_key
  }
}

# ==========================
# AI Foundry (AIServices)
# ==========================
resource "azapi_resource" "aiservices_account" {
  for_each  = { for cfg in var.ai_services_config : cfg.name => cfg }
  type      = "Microsoft.CognitiveServices/accounts@2025-06-01"
  name      = "${each.value.name}-${local.suffix}"
  parent_id = data.azurerm_resource_group.rg.id
  location  = each.value.location
  body = {
    identity = { type = "SystemAssigned" }
    sku      = { name = "S0" }
    kind     = "AIServices"
    properties = {
      allowProjectManagement = true
      customSubDomainName    = lower("${each.value.name}-${local.suffix}")
      disableLocalAuth       = false
      publicNetworkAccess    = "Enabled"
    }
  }
}

resource "azapi_resource" "aiservices_project" {
  for_each  = azapi_resource.aiservices_account
  type      = "Microsoft.CognitiveServices/accounts/projects@2025-04-01-preview"
  name      = "${var.foundry_project_name}-${each.key}"
  location  = each.value.location
  parent_id = each.value.id
  body      = { identity = { type = "SystemAssigned" }, properties = {} }
}

locals {
  cognitive_services_user_role_id = "/subscriptions/${data.azurerm_client_config.current.subscription_id}/providers/Microsoft.Authorization/roleDefinitions/a97b65f3-24c7-4388-baec-2e87135dc908"
  ai_project_manager_role_id      = "/subscriptions/${data.azurerm_client_config.current.subscription_id}/providers/Microsoft.Authorization/roleDefinitions/eadc314b-1a2d-4efa-be10-5d325db5065e"
}

resource "azurerm_role_assignment" "apim_cognitiveservices_user" {
  for_each                         = azapi_resource.aiservices_account
  scope                            = each.value.id
  role_definition_id               = local.cognitive_services_user_role_id
  principal_id                     = data.azurerm_api_management.existing.identity[0].principal_id
  skip_service_principal_aad_check = true
}

resource "azurerm_role_assignment" "deployer_ai_project_manager" {
  for_each           = azapi_resource.aiservices_account
  scope              = each.value.id
  role_definition_id = local.ai_project_manager_role_id
  principal_id       = data.azurerm_client_config.current.object_id
}

resource "azurerm_monitor_diagnostic_setting" "aiservices" {
  for_each                   = azapi_resource.aiservices_account
  name                       = "${each.value.name}-diagnostics"
  target_resource_id         = each.value.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.finops.id
  metric { category = "AllMetrics" }
}

resource "azapi_resource" "aiservices_appinsights_connection" {
  # Create an App Insights connection for each AIServices account.
  # Avoid using any sensitive values in for_each to prevent instance key exposure.
  for_each = azapi_resource.aiservices_account
  type     = "Microsoft.CognitiveServices/accounts/connections@2025-06-01"
  # Connection name must be short to satisfy the service pattern ^[a-zA-Z0-9][a-zA-Z0-9_-]{2,32}$
  name      = "appinsights"
  parent_id = each.value.id
  body = {
    properties = {
      authType                    = "ApiKey"
      category                    = "AppInsights"
      target                      = azurerm_application_insights.finops.id
      useWorkspaceManagedIdentity = false
      isSharedToAll               = false
      sharedUserList              = []
      peRequirement               = "NotRequired"
      peStatus                    = "NotApplicable"
      metadata                    = { ApiType = "Azure", ResourceId = azurerm_application_insights.finops.id }
      credentials                 = { key = azurerm_application_insights.finops.instrumentation_key }
    }
  }
  schema_validation_enabled = false
}

locals {
  deployments = flatten([
    for cfg in var.ai_services_config : [
      for idx, mdl in var.models_config : {
        key         = "${cfg.name}-${mdl.name}"
        account_key = cfg.name
        include     = mdl.aiservice == cfg.name
        model       = mdl
        index       = idx
      }
    ]
  ])
  deployments_map = { for d in local.deployments : d.key => d if d.include }

}
resource "azapi_resource" "model_deployment" {
  for_each  = local.deployments_map
  type      = "Microsoft.CognitiveServices/accounts/deployments@2025-06-01"
  name      = each.value.model.name
  parent_id = azapi_resource.aiservices_account[each.value.account_key].id
  body = {
    sku = { name = each.value.model.sku, capacity = each.value.model.capacity }
    properties = {
      model         = { format = each.value.model.publisher, name = each.value.model.name, version = each.value.model.version }
      raiPolicyName = "Microsoft.DefaultV2"
    }
  }

}

# ==========================
# APIM Inference API
# ==========================
resource "azurerm_api_management_api" "inference" {
  count                 = length(var.ai_services_config) > 0 ? 1 : 0
  name                  = "inference-api"
  resource_group_name   = var.apim_resource_group_name
  api_management_name   = var.apim_name
  revision              = "1"
  display_name          = "Inference API"
  path                  = "${var.inference_api_path}/${local.endpoint_path}"
  protocols             = ["https"]
  subscription_required = true
  import {
    content_format = "openapi+json"
    content_value = file(
      var.inference_api_type == "AzureOpenAI" ?
      "${path.module}/../modules/apim/v2/specs/AIFoundryOpenAI.json" :
      (var.inference_api_type == "AzureAI" ?
        "${path.module}/../modules/apim/v2/specs/AIFoundryAzureAI.json" :
        "${path.module}/../modules/apim/v2/specs/AIFoundryAzureAI.json"
      )
    )
  }
}

resource "azurerm_api_management_api_policy" "inference" {
  count               = length(azurerm_api_management_api.inference) > 0 ? 1 : 0
  resource_group_name = var.apim_resource_group_name
  api_management_name = var.apim_name
  api_name            = azurerm_api_management_api.inference[0].name
  xml_content = templatefile("${path.module}/../policy.xml", {
    backend_id  = local.backend_id,
    api_version = var.inference_api_version
  })
}

resource "azapi_resource" "apim_backend" {
  for_each  = { for cfg in var.ai_services_config : cfg.name => cfg }
  type      = "Microsoft.ApiManagement/service/backends@2024-06-01-preview"
  name      = each.value.name
  parent_id = data.azurerm_api_management.existing.id
  body = {
    properties = {
      description = "Inference backend"
      url         = "https://${each.value.name}-${local.suffix}.services.ai.azure.com/${local.endpoint_path}"
      protocol    = "http"
      credentials = { managedIdentity = { resource = "https://cognitiveservices.azure.com" } }
      circuitBreaker = var.configure_circuit_breaker ? {
        rules = [{
          name             = "InferenceBreakerRule"
          tripDuration     = "PT1M"
          acceptRetryAfter = true
          failureCondition = { count = 1, interval = "PT5M", errorReasons = ["Server errors"], statusCodeRanges = [{ min = 429, max = 429 }] }
        }]
      } : null
    }
  }
  schema_validation_enabled = false
}

resource "azapi_resource" "apim_backend_pool" {
  count     = length(var.ai_services_config) > 1 ? 1 : 0
  type      = "Microsoft.ApiManagement/service/backends@2024-06-01-preview"
  name      = "inference-backend-pool"
  parent_id = data.azurerm_api_management.existing.id
  body = {
    properties = {
      description = "Load balancer for multiple inference endpoints"
      type        = "Pool"
      pool = {
        services = [for cfg in var.ai_services_config : {
          id       = "/backends/${cfg.name}"
          priority = try(cfg.priority, null)
          weight   = try(cfg.weight, null)
        }]
      }
    }
  }
  schema_validation_enabled = false
}

resource "azapi_resource" "api_diagnostics_applicationinsights" {
  count     = length(azurerm_api_management_api.inference) > 0 ? 1 : 0
  type      = "Microsoft.ApiManagement/service/apis/diagnostics@2024-06-01-preview"
  name      = "applicationinsights"
  parent_id = azurerm_api_management_api.inference[0].id
  body = {
    properties = {
      alwaysLog          = "allErrors"
      verbosity          = "verbose"
      logClientIp        = true
      loggerId           = azurerm_api_management_logger.appinsights.id
      sampling           = { samplingType = "fixed", percentage = 100 }
      frontend           = { request = { headers = [], body = { bytes = 0 } }, response = { headers = [], body = { bytes = 0 } } }
      backend            = { request = { headers = [], body = { bytes = 0 } }, response = { headers = [], body = { bytes = 0 } } }
      largeLanguageModel = { logs = "enabled", requests = { messages = "all", maxSizeInBytes = 262144 }, responses = { messages = "all", maxSizeInBytes = 262144 } }
    }
  }
}

# Create custom tables to ensure KQL queries resolve immediately (even before ingestion)
resource "azapi_resource" "pricing_table" {
  type      = "Microsoft.OperationalInsights/workspaces/tables@2023-09-01"
  name      = "PRICING_CL"
  parent_id = azurerm_log_analytics_workspace.finops.id
  body = {
    properties = {
      totalRetentionInDays = 4383
      plan                 = "Analytics"
      schema = {
        name        = "PRICING_CL"
        description = "OpenAI models pricing table for ${azurerm_log_analytics_workspace.finops.workspace_id}"
        columns = [
          {
            name = "TimeGenerated"
            type = "datetime"
          },
          {
            name = "Model"
            type = "string"
          },
          {
            name = "InputTokensPrice"
            type = "real"
          },
          {
            name = "OutputTokensPrice"
            type = "real"
          }
        ]
      }
      retentionInDays = 730
    }
  }
}

resource "azapi_resource" "subscription_quota_table" {
  type      = "Microsoft.OperationalInsights/workspaces/tables@2023-09-01"
  name      = "SUBSCRIPTION_QUOTA_CL"
  parent_id = azurerm_log_analytics_workspace.finops.id
  body = {
    properties = {
      totalRetentionInDays = 4383
      plan                 = "Analytics"
      schema = {
        name        = "SUBSCRIPTION_QUOTA_CL"
        description = "APIM subscriptions quota table for ${azurerm_log_analytics_workspace.finops.workspace_id}"
        columns = [
          {
            name = "TimeGenerated"
            type = "datetime"
          },
          {
            name = "Subscription"
            type = "string"
          },
          {
            name = "CostQuota"
            type = "real"
          }
        ]
      }
      retentionInDays = 730
    }
  }
}

# Data Collection Rules for custom tables
resource "azapi_resource" "pricing_dcr" {
  type      = "Microsoft.Insights/dataCollectionRules@2023-03-11"
  name      = "dcr-pricing-${local.suffix}"
  location  = var.location
  parent_id = data.azurerm_resource_group.rg.id
  body = {
    kind = "Direct"
    properties = {
      streamDeclarations = {
        "Custom-Json-PRICING_CL" = {
          columns = [
            { name = "TimeGenerated", type = "datetime" },
            { name = "Model", type = "string" },
            { name = "InputTokensPrice", type = "real" },
            { name = "OutputTokensPrice", type = "real" }
          ]
        }
      }
      destinations = {
        logAnalytics = [
          {
            workspaceResourceId = azurerm_log_analytics_workspace.finops.id
            name                = azurerm_log_analytics_workspace.finops.name
          }
        ]
      }
      dataFlows = [
        {
          streams      = ["Custom-Json-PRICING_CL"]
          destinations = [azurerm_log_analytics_workspace.finops.name]
          transformKql = "source"
          outputStream = "Custom-PRICING_CL"
        }
      ]
    }
  }
}

resource "azapi_resource" "quota_dcr" {
  type      = "Microsoft.Insights/dataCollectionRules@2023-03-11"
  name      = "dcr-quota-${local.suffix}"
  location  = var.location
  parent_id = data.azurerm_resource_group.rg.id
  body = {
    kind = "Direct"
    properties = {
      streamDeclarations = {
        "Custom-Json-SUBSCRIPTION_QUOTA_CL" = {
          columns = [
            { name = "TimeGenerated", type = "datetime" },
            { name = "Subscription", type = "string" },
            { name = "CostQuota", type = "real" }
          ]
        }
      }
      destinations = {
        logAnalytics = [
          {
            workspaceResourceId = azurerm_log_analytics_workspace.finops.id
            name                = azurerm_log_analytics_workspace.finops.name
          }
        ]
      }
      dataFlows = [
        {
          streams      = ["Custom-Json-SUBSCRIPTION_QUOTA_CL"]
          destinations = [azurerm_log_analytics_workspace.finops.name]
          transformKql = "source"
          outputStream = "Custom-SUBSCRIPTION_QUOTA_CL"
        }
      ]
    }
  }
}

# Role assignments for DCR data ingestion
locals {
  monitoring_metrics_publisher_role_id = "/subscriptions/${data.azurerm_client_config.current.subscription_id}/providers/Microsoft.Authorization/roleDefinitions/3913510d-42f4-4e42-8a64-420c390055eb"
}

resource "azurerm_role_assignment" "pricing_dcr_publisher" {
  scope              = azapi_resource.pricing_dcr.id
  role_definition_id = local.monitoring_metrics_publisher_role_id
  principal_id       = data.azurerm_client_config.current.object_id
}

resource "azurerm_role_assignment" "quota_dcr_publisher" {
  scope              = azapi_resource.quota_dcr.id
  role_definition_id = local.monitoring_metrics_publisher_role_id
  principal_id       = data.azurerm_client_config.current.object_id
}

# Logic App Workflow for updating subscription state
resource "azapi_resource" "logic_app" {
  type      = "Microsoft.Logic/workflows@2019-05-01"
  name      = "la-update-sub-${local.suffix}"
  location  = var.location
  parent_id = data.azurerm_resource_group.rg.id
  identity {
    type = "SystemAssigned"
  }
  body = {
    properties = {
      state = "Enabled"
      definition = {
        "$schema"      = "https://schema.management.azure.com/providers/Microsoft.Logic/schemas/2016-06-01/workflowdefinition.json#"
        contentVersion = "1.0.0.0"
        parameters     = { "$connections" = { defaultValue = {}, type = "Object" } }
        triggers = {
          When_an_Alert_is_Received = {
            type   = "Request"
            kind   = "Http"
            inputs = { schema = { type = "object", properties = { schemaId = { type = "string" }, data = { type = "object" } } } }
          }
        }
        actions = {
          Update_APIM_Subscription_Status = {
            runAfter = {}
            type     = "Http"
            inputs = {
              uri            = "https://management.azure.com/subscriptions/${data.azurerm_client_config.current.subscription_id}/resourceGroups/${var.apim_resource_group_name}/providers/Microsoft.ApiManagement/service/${var.apim_name}/subscriptions/@{triggerBody()?['data']?['alertContext']?['condition']?['allOf']?[0]?['dimensions']?[0]?['value']}?api-version=2024-06-01-preview"
              method         = "PATCH"
              headers        = { "Content-Type" = "application/json" }
              body           = { properties = { state = "@if(contains(triggerBody()?['data']?['essentials']?['alertRule'],'suspend'),'suspended','active')" } }
              authentication = { type = "ManagedServiceIdentity", audience = "https://management.azure.com/" }
            }
            runtimeConfiguration = { contentTransfer = { transferMode = "Chunked" } }
          }
        }
        outputs = {}
      }
    }
  }
}

data "azurerm_client_config" "current" {}

# Diagnostic settings for Logic App
resource "azurerm_monitor_diagnostic_setting" "logicapp" {
  name                       = "workflowDiagnosticSettings"
  target_resource_id         = azapi_resource.logic_app.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.finops.id
  enabled_log {
    category_group = "AllLogs"
  }
  metric {
    category = "AllMetrics"
  }
}

# Action Group that calls the Logic App trigger
# Get callback URL for the HTTP trigger
data "azapi_resource_action" "logicapp_callback" {
  type                   = "Microsoft.Logic/workflows/triggers@2019-05-01"
  resource_id            = "${azapi_resource.logic_app.id}/triggers/When_an_Alert_is_Received"
  action                 = "listCallbackUrl"
  response_export_values = ["value"]
}

resource "azurerm_monitor_action_group" "update_sub" {
  name                = "actiongroup-update-sub-${local.suffix}"
  resource_group_name = var.resource_group_name
  short_name          = "UpdateSub"
  logic_app_receiver {
    name                    = "update-subscription-state"
    resource_id             = azapi_resource.logic_app.id
    callback_url            = data.azapi_resource_action.logicapp_callback.output.value
    use_common_alert_schema = true
  }
}

# Scheduled query alerts
resource "azurerm_monitor_scheduled_query_rules_alert_v2" "suspend_sub" {
  name                 = "alert-suspend-sub-${local.suffix}"
  location             = var.location
  resource_group_name  = var.resource_group_name
  display_name         = "alert-suspend-subscriptions"
  severity             = 3
  enabled              = true
  evaluation_frequency = "PT5M"
  window_duration      = "PT5M"
  scopes               = [azurerm_log_analytics_workspace.finops.id]
  criteria {
    query                   = <<-KQL
      let llmHeaderLogs = ApiManagementGatewayLlmLog
          | where TimeGenerated >= startofmonth(now()) and TimeGenerated <= endofmonth(now())
          | where DeploymentName != '';
      let llmLogsWithSubscriptionId = llmHeaderLogs
          | join kind=leftouter ApiManagementGatewayLogs on CorrelationId
          | project SubscriptionName = ApimSubscriptionId, DeploymentName, PromptTokens, CompletionTokens, TotalTokens;
      llmLogsWithSubscriptionId
      | join kind=inner (
          PRICING_CL
          | summarize arg_max(TimeGenerated, *) by Model
          | project Model, InputTokensPrice, OutputTokensPrice
        ) on $left.DeploymentName == $right.Model
      | extend InputCost = PromptTokens * InputTokensPrice
      | extend OutputCost = CompletionTokens * OutputTokensPrice
      | summarize InputCost = sum(InputCost), OutputCost = sum(OutputCost) by SubscriptionName
      | extend TotalCost = (InputCost + OutputCost) / 1000
      | join kind=inner (
          SUBSCRIPTION_QUOTA_CL
          | summarize arg_max(TimeGenerated, *) by Subscription
          | project Subscription, CostQuota
        ) on $left.SubscriptionName == $right.Subscription
      | project SubscriptionName, CostQuota, TotalCost
      | where TotalCost > CostQuota
    KQL
    time_aggregation_method = "Count"
    operator                = "GreaterThan"
    threshold               = 0
    dimension {
      name     = "SubscriptionName"
      operator = "Exclude"
      values   = ["null"]
    }
    failing_periods {
      number_of_evaluation_periods             = 1
      minimum_failing_periods_to_trigger_alert = 1
    }
  }
  action {
    action_groups = [azurerm_monitor_action_group.update_sub.id]
  }
  depends_on = [
    azapi_resource.pricing_table,
    azapi_resource.subscription_quota_table
  ]
}

resource "azurerm_monitor_scheduled_query_rules_alert_v2" "activate_sub" {
  name                 = "alert-activate-sub-${local.suffix}"
  location             = var.location
  resource_group_name  = var.resource_group_name
  display_name         = "alert-activate-subscriptions"
  severity             = 3
  enabled              = true
  evaluation_frequency = "PT5M"
  window_duration      = "PT5M"
  scopes               = [azurerm_log_analytics_workspace.finops.id]
  criteria {
    query                   = <<-KQL
      let llmHeaderLogs = ApiManagementGatewayLlmLog
          | where TimeGenerated >= startofmonth(now()) and TimeGenerated <= endofmonth(now())
          | where DeploymentName != '';
      let llmLogsWithSubscriptionId = llmHeaderLogs
          | join kind=leftouter ApiManagementGatewayLogs on CorrelationId
          | project SubscriptionName = ApimSubscriptionId, DeploymentName, PromptTokens, CompletionTokens, TotalTokens;
      llmLogsWithSubscriptionId
      | join kind=inner (
          PRICING_CL
          | summarize arg_max(TimeGenerated, *) by Model
          | project Model, InputTokensPrice, OutputTokensPrice
        ) on $left.DeploymentName == $right.Model
      | extend InputCost = PromptTokens * InputTokensPrice
      | extend OutputCost = CompletionTokens * OutputTokensPrice
      | summarize InputCost = sum(InputCost), OutputCost = sum(OutputCost) by SubscriptionName
      | extend TotalCost = (InputCost + OutputCost) / 1000
      | join kind=inner (
          SUBSCRIPTION_QUOTA_CL
          | summarize arg_max(TimeGenerated, *) by Subscription
          | project Subscription, CostQuota
        ) on $left.SubscriptionName == $right.Subscription
      | project SubscriptionName, CostQuota, TotalCost
      | where TotalCost <= CostQuota
    KQL
    time_aggregation_method = "Count"
    operator                = "GreaterThan"
    threshold               = 0
    dimension {
      name     = "SubscriptionName"
      operator = "Exclude"
      values   = ["null"]
    }
    failing_periods {
      number_of_evaluation_periods             = 1
      minimum_failing_periods_to_trigger_alert = 1
    }
  }
  action {
    action_groups = [azurerm_monitor_action_group.update_sub.id]
  }
  depends_on = [
    azapi_resource.pricing_table,
    azapi_resource.subscription_quota_table
  ]
}

# Workbooks
resource "random_uuid" "wb_alerts" {}

resource "azurerm_application_insights_workbook" "alerts" {
  count               = var.workbooks_enabled ? 1 : 0
  name                = random_uuid.wb_alerts.result
  location            = var.location
  resource_group_name = var.resource_group_name
  display_name        = "Alerts Workbook"
  data_json           = file("${path.module}/../workbooks/alerts.json")
  category            = "workbook"
  source_id           = lower(azurerm_log_analytics_workspace.finops.id)
}

resource "random_uuid" "wb_openai" {}

resource "azurerm_application_insights_workbook" "openai_insights" {
  count               = var.workbooks_enabled ? 1 : 0
  name                = random_uuid.wb_openai.result
  location            = var.location
  resource_group_name = var.resource_group_name
  display_name        = "Azure OpenAI Insights"
  data_json           = file("${path.module}/../workbooks/azure-openai-insights.json")
  category            = "workbook"
  source_id           = lower(azurerm_log_analytics_workspace.finops.id)
}

resource "random_uuid" "wb_cost" {}

resource "azurerm_application_insights_workbook" "cost_analysis" {
  count               = var.workbooks_enabled ? 1 : 0
  name                = random_uuid.wb_cost.result
  location            = var.location
  resource_group_name = var.resource_group_name
  display_name        = "Cost Analysis"
  data_json           = replace(file("${path.module}/../workbooks/cost-analysis.json"), "{workspace-id}", azurerm_log_analytics_workspace.finops.id)
  category            = "workbook"
  source_id           = lower(azurerm_log_analytics_workspace.finops.id)
}

# APIM Products and Policies (optional)
resource "azurerm_api_management_product" "product" {
  for_each              = { for p in var.apim_products : p.name => p }
  resource_group_name   = var.apim_resource_group_name
  api_management_name   = var.apim_name
  product_id            = each.value.name
  display_name          = each.value.display_name
  approval_required     = false
  subscription_required = true
  published             = true
}

resource "azurerm_api_management_product_policy" "product" {
  for_each            = azurerm_api_management_product.product
  resource_group_name = var.apim_resource_group_name
  api_management_name = var.apim_name
  product_id          = each.value.product_id
  xml_content         = templatefile("${path.module}/../products-policy.xml", { tokens_per_minute = tostring(local.products_map[each.key].tpm) })
}

resource "azurerm_api_management_product_api" "link" {
  for_each            = var.apim_link_api_id == "" ? {} : azurerm_api_management_product.product
  resource_group_name = var.apim_resource_group_name
  api_management_name = var.apim_name
  product_id          = each.value.product_id
  api_name            = basename(var.apim_link_api_id)
}

# Link created Inference API to products (if any products defined)
resource "azurerm_api_management_product_api" "link_inference" {
  for_each            = length(azurerm_api_management_api.inference) > 0 ? azurerm_api_management_product.product : {}
  resource_group_name = var.apim_resource_group_name
  api_management_name = var.apim_name
  product_id          = each.value.product_id
  api_name            = azurerm_api_management_api.inference[0].name
}

# APIM Subscriptions (optional)
resource "azurerm_api_management_subscription" "sub" {
  for_each            = { for s in var.apim_subscriptions : s.name => s }
  resource_group_name = var.apim_resource_group_name
  api_management_name = var.apim_name
  subscription_id     = each.value.name
  display_name        = each.value.display_name
  product_id          = azurerm_api_management_product.product[each.value.product].id
  state               = "active"
}
