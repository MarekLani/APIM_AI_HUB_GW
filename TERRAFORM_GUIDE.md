# Terraform Deployment Guide

This guide provides comprehensive instructions for deploying the Azure API Management infrastructure using Terraform.

## Table of Contents
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Detailed Setup](#detailed-setup)
- [Module Structure](#module-structure)
- [Deployment Options](#deployment-options)
- [Troubleshooting](#troubleshooting)
- [Advanced Configuration](#advanced-configuration)

## Prerequisites

### Required Tools
All required tools are pre-installed in the dev container:
- **Terraform** >= 1.0 (installed via dev container feature)
- **Azure CLI** (for authentication)
- **TFLint** (for linting Terraform code)
- **Terragrunt** (for advanced orchestration, optional)

### Azure Requirements
- An active Azure subscription
- Appropriate permissions to create:
  - Resource Groups
  - Virtual Networks and Subnets
  - API Management instances (Standard v2)
  - Private Endpoints and DNS Zones
  - Cognitive Services (AI Services)
  - Log Analytics Workspaces
  - Application Insights

### Verify Installation

```bash
# Check Terraform version
terraform version

# Check Azure CLI authentication
az account show

# If not logged in
az login
```

## Quick Start

### 1. Configure Variables

Copy the example variables file and customize:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` with your values:

```hcl
# Basic Configuration
location            = "West Europe"
environment         = "dev"
project_name        = "apim"
company_name        = "YourCompany"

# API Management Configuration
apim_publisher_name  = "Your Organization"
apim_publisher_email = "admin@yourcompany.com"
apim_sku_name        = "StandardV2_1"

# Security: Restrict to your IP ranges
allowed_source_ip_ranges = ["YOUR.IP.RANGE/24"]
```

### 2. Initialize Terraform

```bash
# Initialize Terraform providers and modules
terraform init
```

### 3. Validate Configuration

```bash
# Validate Terraform configuration
terraform validate

# Check for formatting issues
terraform fmt -check

# (Optional) Run TFLint for additional checks
tflint
```

### 4. Plan Deployment

```bash
# Generate and review execution plan
terraform plan -out=tfplan

# Review the plan carefully before applying
```

### 5. Deploy Infrastructure

```bash
# Apply the configuration
terraform apply tfplan

# Or apply without pre-generated plan (will prompt for confirmation)
terraform apply
```

### 6. View Outputs

```bash
# Display all outputs
terraform output

# Display specific output
terraform output apim_gateway_url

# Display sensitive outputs (e.g., subscription keys)
terraform output -json apim_subscriptions_info
```

## Detailed Setup

### Module Structure

The project consists of three main Terraform configurations:

#### 1. Root Module (Main Infrastructure)
**Location:** `/workspaces/APIMDeploy/`

**Creates:**
- Resource Group
- Virtual Network with subnets (APIM, Private Endpoints, VM)
- Network Security Groups
- API Management (Standard v2) instance
- Private Endpoints for APIM Gateway
- Private DNS Zone and VNet Link

**Key Files:**
- `main.tf` - Main infrastructure resources
- `variables.tf` - Input variables
- `outputs.tf` - Output values
- `terraform.tf` - Provider configuration
- `terraform.tfvars` - Your custom values

#### 2. FinOps Framework Module
**Location:** `/workspaces/APIMDeploy/finops-framework/terraform/`

**Creates:**
- Log Analytics Workspace
- Application Insights
- AI Services (Azure AI Foundry) accounts
- AI model deployments
- APIM Inference API
- APIM Backends and Backend Pools
- Cost monitoring workbooks
- Automated alerts for subscription management
- Logic Apps for quota enforcement

**Purpose:** Provides cost management and monitoring for AI/LLM workloads through APIM.

#### 3. MCP (Model Context Protocol) Module
**Location:** `/workspaces/APIMDeploy/mcp-from-api/terraform/`

**Creates:**
- APIM Backend for MCP server
- APIM API with MCP type
- API diagnostics and policies

**Purpose:** Integrates Microsoft Learn MCP server into APIM.

## Deployment Options

### Option 1: Full Stack Deployment (Recommended for First Deployment)

Deploy everything including APIM, FinOps monitoring, and optional MCP integration:

```bash
# 1. Configure all variables in terraform.tfvars
cat > terraform.tfvars <<EOF
location            = "West Europe"
environment         = "dev"
company_name        = "mycompany"
apim_publisher_name  = "MyCompany"
apim_publisher_email = "admin@mycompany.com"

# Enable FinOps with AI Services
ai_services_config = [
  {
    name     = "aisvc-euwe"
    location = "westeurope"
  }
]

models_config = [
  {
    aiservice = "aisvc-euwe"
    name      = "gpt-4o-mini"
    publisher = "OpenAI"
    version   = "2024-10-01"
    sku       = "Standard"
    capacity  = 1
  }
]

# Optional: Enable MCP
mcp_enable       = true
mcp_backend_url  = "https://your-mcp-server.example.com"
EOF

# 2. Deploy
terraform init
terraform plan -out=tfplan
terraform apply tfplan
```

### Option 2: APIM Only (Without FinOps)

Deploy just the core APIM infrastructure:

```bash
# In terraform.tfvars, leave ai_services_config empty
ai_services_config = []
models_config      = []
mcp_enable         = false

terraform init
terraform plan -out=tfplan
terraform apply tfplan
```

### Option 3: Add FinOps to Existing APIM

If you already have APIM deployed and want to add FinOps monitoring:

```bash
# Update terraform.tfvars to include AI services
ai_services_config = [
  {
    name     = "aisvc-euwe"
    location = "westeurope"
  }
]

models_config = [
  {
    aiservice = "aisvc-euwe"
    name      = "gpt-4o-mini"
    publisher = "OpenAI"
    version   = "2024-10-01"
    sku       = "Standard"
    capacity  = 1
  }
]

# Apply changes
terraform plan -out=tfplan
terraform apply tfplan
```

### Option 4: Targeted Module Deployment

Deploy or update specific modules:

```bash
# Deploy only the FinOps module
terraform plan -target=module.finops_framework -out=tfplan
terraform apply tfplan

# Deploy only the MCP module
terraform plan -target=module.mcp_ms_learn -out=tfplan
terraform apply tfplan
```

## Advanced Configuration

### Remote State Management

For team collaboration, configure remote state in `terraform.tf`:

```hcl
terraform {
  backend "azurerm" {
    resource_group_name  = "rg-terraform-state"
    storage_account_name = "stterraformstate"
    container_name       = "tfstate"
    key                  = "apim.terraform.tfstate"
  }
}
```

Initialize the backend:

```bash
# Create storage account first
az group create -n rg-terraform-state -l westeurope
az storage account create -n stterraformstate -g rg-terraform-state -l westeurope --sku Standard_LRS
az storage container create -n tfstate --account-name stterraformstate

# Reconfigure Terraform to use remote backend
terraform init -migrate-state
```

### Workspaces for Multiple Environments

Use Terraform workspaces to manage multiple environments:

```bash
# Create and switch to dev workspace
terraform workspace new dev
terraform workspace select dev

# Create and switch to prod workspace
terraform workspace new prod
terraform workspace select prod

# List workspaces
terraform workspace list

# Deploy to current workspace
terraform apply
```

Use workspace in variable configuration:

```hcl
# In main.tf locals
locals {
  environment = terraform.workspace
  name_prefix = "${var.company_name}-${var.project_name}-${terraform.workspace}"
}
```

### Variable Validation

The configuration includes built-in validation. Example errors:

```bash
# Invalid SKU
Error: Invalid value for variable
│ 
│   on variables.tf line 32:
│   32: variable "apim_sku_name" {
│ 
│ The apim_sku_name must be a valid Standard v2 SKU (StandardV2_1, StandardV2_2, StandardV2_4, or StandardV2_8).
```

### Using Variable Files

Organize variables by environment:

```bash
# Create environment-specific variable files
terraform.tfvars.dev
terraform.tfvars.prod

# Deploy using specific variable file
terraform apply -var-file="terraform.tfvars.dev"
```

### State Management Commands

```bash
# List resources in state
terraform state list

# Show specific resource
terraform state show azurerm_api_management.main

# Remove resource from state (without deleting)
terraform state rm azurerm_api_management.main

# Import existing resource
terraform import azurerm_api_management.main /subscriptions/{id}/resourceGroups/{rg}/providers/Microsoft.ApiManagement/service/{name}
```

## Troubleshooting

### Common Issues

#### 1. APIM Deployment Timeout

**Problem:** APIM takes 30-45 minutes to deploy and may timeout.

**Solution:**
```bash
# Increase timeout in your shell
export TF_CLI_ARGS_apply="-parallelism=10 -lock-timeout=60m"
terraform apply

# Or wait and retry
terraform apply -refresh=true
```

#### 2. Authentication Errors

**Problem:** `Error: building account: could not acquire access token`

**Solution:**
```bash
# Re-login to Azure CLI
az logout
az login

# Set specific subscription
az account set --subscription "Your Subscription Name"

# Verify
az account show
```

#### 3. Resource Already Exists

**Problem:** `A resource with the ID already exists`

**Solution:**
```bash
# Import the existing resource
terraform import azurerm_resource_group.main /subscriptions/{sub-id}/resourceGroups/{rg-name}

# Or remove from state if managed elsewhere
terraform state rm azurerm_resource_group.main
```

#### 4. Network Conflicts

**Problem:** `Subnet address prefix overlaps with existing subnet`

**Solution:**
```hcl
# In terraform.tfvars, adjust IP ranges
vnet_address_space                     = ["10.1.0.0/16"]
apim_subnet_address_prefix             = "10.1.1.0/24"
private_endpoint_subnet_address_prefix = "10.1.2.0/24"
vm_subnet_address_prefix               = "10.1.3.0/24"
```

#### 5. Provider Version Conflicts

**Problem:** `Failed to query available provider packages`

**Solution:**
```bash
# Clear Terraform cache
rm -rf .terraform .terraform.lock.hcl

# Re-initialize
terraform init -upgrade
```

#### 6. Module Not Found

**Problem:** `Module not found: module.finops_framework`

**Solution:**
```bash
# Initialize and update modules
terraform init -upgrade

# Get modules explicitly
terraform get -update
```

### Debugging

Enable detailed logging:

```bash
# Set log level (TRACE, DEBUG, INFO, WARN, ERROR)
export TF_LOG=DEBUG
export TF_LOG_PATH=./terraform-debug.log

# Run command
terraform apply

# Disable logging
unset TF_LOG
unset TF_LOG_PATH
```

### Validation Tools

```bash
# Validate syntax
terraform validate

# Check formatting
terraform fmt -check -recursive

# Format all files
terraform fmt -recursive

# Run TFLint (if available)
tflint

# Check for security issues with tfsec (if available)
tfsec .
```

## Maintenance Operations

### Updating Resources

```bash
# View changes before applying
terraform plan

# Apply changes
terraform apply

# Auto-approve (use with caution)
terraform apply -auto-approve
```

### Destroying Resources

```bash
# Destroy everything
terraform destroy

# Destroy specific resource
terraform destroy -target=azurerm_application_insights.main

# Destroy with auto-approve (DANGEROUS)
terraform destroy -auto-approve
```

### Resource Replacement

```bash
# Force replacement of a specific resource
terraform apply -replace=azurerm_api_management.main

# Taint resource for replacement (older method)
terraform taint azurerm_api_management.main
terraform apply
```

### Drift Detection

```bash
# Check for configuration drift
terraform plan -detailed-exitcode

# Refresh state to match reality
terraform apply -refresh-only
```

## CI/CD Integration

### GitHub Actions Example

```yaml
name: Terraform Deploy

on:
  push:
    branches: [main]
  pull_request:
    branches: [main]

jobs:
  terraform:
    runs-on: ubuntu-latest
    
    steps:
    - uses: actions/checkout@v3
    
    - name: Setup Terraform
      uses: hashicorp/setup-terraform@v2
      with:
        terraform_version: 1.10.1
    
    - name: Azure Login
      uses: azure/login@v1
      with:
        creds: ${{ secrets.AZURE_CREDENTIALS }}
    
    - name: Terraform Init
      run: terraform init
    
    - name: Terraform Validate
      run: terraform validate
    
    - name: Terraform Plan
      run: terraform plan -out=tfplan
    
    - name: Terraform Apply
      if: github.ref == 'refs/heads/main'
      run: terraform apply -auto-approve tfplan
```

### Azure DevOps Pipeline Example

```yaml
trigger:
  branches:
    include:
    - main

pool:
  vmImage: 'ubuntu-latest'

steps:
- task: TerraformInstaller@0
  inputs:
    terraformVersion: '1.10.1'

- task: AzureCLI@2
  inputs:
    azureSubscription: 'Azure Service Connection'
    scriptType: 'bash'
    scriptLocation: 'inlineScript'
    inlineScript: |
      terraform init
      terraform validate
      terraform plan -out=tfplan
      terraform apply -auto-approve tfplan
```

## Best Practices

### 1. Always Use Version Control
- Never commit `terraform.tfvars` with sensitive data
- Use `.gitignore` for state files and sensitive configs

### 2. Use Remote State
- Store state in Azure Storage Account
- Enable state locking
- Use separate state per environment

### 3. Plan Before Apply
- Always run `terraform plan` first
- Review changes carefully
- Use `-out` flag to save plan

### 4. Use Modules
- Keep modules focused and reusable
- Version control module sources
- Document module inputs/outputs

### 5. Security
- Never hardcode secrets
- Use Azure Key Vault for sensitive data
- Restrict IP ranges appropriately
- Enable audit logging

### 6. Cost Management
- Use tags consistently
- Review planned changes for cost impact
- Start with smaller SKUs for testing
- Clean up unused resources

## Additional Resources

- [Terraform Azure Provider Documentation](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs)
- [Azure API Management Documentation](https://learn.microsoft.com/en-us/azure/api-management/)
- [Terraform Best Practices](https://www.terraform.io/docs/cloud/guides/recommended-practices/index.html)
- [Azure Terraform Examples](https://github.com/Azure/terraform-azurerm-examples)

## Support

For issues related to:
- **Terraform:** Check [Terraform Issues](https://github.com/hashicorp/terraform/issues)
- **Azure Provider:** Check [Azure Provider Issues](https://github.com/hashicorp/terraform-provider-azurerm/issues)
- **This Project:** Open an issue in this repository

---

**Last Updated:** November 2025
