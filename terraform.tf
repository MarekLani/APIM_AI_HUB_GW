# Terraform configuration
terraform {
  required_version = ">= 1.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "= 4.36.0"
    }
    azapi = {
      source  = "Azure/azapi"
      version = "~> 2.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.1"
    }
  }

  # Optional: Configure remote state backend
  # backend "azurerm" {
  #   resource_group_name  = "rg-terraform-state"
  #   storage_account_name = "stterraformstate"
  #   container_name       = "tfstate"
  #   key                  = "apim.terraform.tfstate"
  # }
}

# Configure the Azure Provider
provider "azurerm" {
  # Optionally set subscription/tenant explicitly. If null, provider will use Azure CLI or ARM_* env vars.
  subscription_id = var.subscription_id
  tenant_id       = var.tenant_id
  features {
    api_management {
      purge_soft_delete_on_destroy = true
      recover_soft_deleted         = true
    }

    key_vault {
      purge_soft_delete_on_destroy    = true
      recover_soft_deleted_key_vaults = true
    }

    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }
}

# Configure the AzAPI Provider for Standard v2 features
provider "azapi" {
  skip_provider_registration = false
}