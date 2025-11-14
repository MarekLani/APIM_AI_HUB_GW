# Terraform Quick Reference

Quick reference for common Terraform commands used in this project.

## Essential Commands

### Initialization & Setup
```bash
# Initialize Terraform (first time)
terraform init

# Upgrade providers
terraform init -upgrade

# Reconfigure backend
terraform init -reconfigure

# Migrate state (e.g., local to remote)
terraform init -migrate-state
```

### Planning & Applying
```bash
# Show execution plan
terraform plan

# Save plan to file
terraform plan -out=tfplan

# Apply changes
terraform apply

# Apply saved plan
terraform apply tfplan

# Apply without confirmation (use with caution)
terraform apply -auto-approve

# Apply specific resource
terraform apply -target=azurerm_api_management.main
```

### Validation & Formatting
```bash
# Validate configuration
terraform validate

# Format code
terraform fmt

# Format recursively
terraform fmt -recursive

# Check formatting (CI/CD)
terraform fmt -check -recursive
```

### State Management
```bash
# List resources in state
terraform state list

# Show resource details
terraform state show azurerm_api_management.main

# Remove resource from state
terraform state rm azurerm_resource_group.main

# Move resource in state
terraform state mv SOURCE DESTINATION

# Import existing resource
terraform import azurerm_api_management.main /subscriptions/{id}/resourceGroups/{rg}/providers/Microsoft.ApiManagement/service/{name}

# Refresh state
terraform apply -refresh-only

# Show current state
terraform show
```

### Outputs
```bash
# Show all outputs
terraform output

# Show specific output
terraform output apim_gateway_url

# Show outputs in JSON
terraform output -json

# Show sensitive output
terraform output -json apim_subscriptions_info
```

### Workspace Management
```bash
# List workspaces
terraform workspace list

# Create workspace
terraform workspace new dev

# Switch workspace
terraform workspace select prod

# Show current workspace
terraform workspace show

# Delete workspace
terraform workspace delete staging
```

### Destruction
```bash
# Plan destruction
terraform plan -destroy

# Destroy all resources
terraform destroy

# Destroy without confirmation (dangerous)
terraform destroy -auto-approve

# Destroy specific resource
terraform destroy -target=azurerm_application_insights.main
```

### Module Management
```bash
# Get/update modules
terraform get

# Update modules
terraform get -update
```

## Project-Specific Commands

### Deploy Everything
```bash
# Full deployment with all modules
terraform init
terraform plan -out=tfplan
terraform apply tfplan
```

### Deploy Only APIM (No FinOps)
```bash
# Edit terraform.tfvars: set ai_services_config = []
terraform plan -out=tfplan
terraform apply tfplan
```

### Deploy Only FinOps Module
```bash
terraform plan -target=module.finops_framework -out=tfplan
terraform apply tfplan
```

### Deploy Only MCP Module
```bash
terraform plan -target=module.mcp_ms_learn -out=tfplan
terraform apply tfplan
```

### View Module Outputs
```bash
# FinOps outputs
terraform output pricing_dcr_immutable_id
terraform output pricing_dcr_endpoint
terraform output apim_subscriptions_info

# MCP outputs
terraform output mcp_api_id
terraform output mcp_backend_id
```

## Debugging

### Enable Logging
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

### Troubleshooting
```bash
# Check for drift
terraform plan -detailed-exitcode

# Validate providers
terraform providers

# Show provider schema
terraform providers schema -json

# Refresh state without applying
terraform refresh
```

## Azure Authentication

### Login
```bash
# Login to Azure
az login

# Set subscription
az account set --subscription "subscription-name-or-id"

# Show current account
az account show

# List subscriptions
az account list --output table
```

### Service Principal (CI/CD)
```bash
# Create service principal
az ad sp create-for-rbac --name "terraform-sp" --role Contributor

# Set environment variables
export ARM_CLIENT_ID="app-id"
export ARM_CLIENT_SECRET="password"
export ARM_SUBSCRIPTION_ID="subscription-id"
export ARM_TENANT_ID="tenant-id"
```

## Variables

### Using Variable Files
```bash
# Use specific variable file
terraform apply -var-file="terraform.tfvars.dev"

# Use multiple variable files
terraform apply -var-file="base.tfvars" -var-file="dev.tfvars"
```

### Setting Variables via CLI
```bash
# Set single variable
terraform apply -var="location=westeurope"

# Set multiple variables
terraform apply -var="location=westeurope" -var="environment=prod"
```

### Environment Variables
```bash
# Set variable via environment
export TF_VAR_location="westeurope"
export TF_VAR_environment="prod"

terraform apply
```

## Common Workflows

### Initial Setup
```bash
az login
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars
terraform init
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
```

### Update Infrastructure
```bash
# Edit .tf files or terraform.tfvars
terraform fmt
terraform validate
terraform plan
terraform apply
```

### Add New Module
```bash
# Add module configuration to main.tf
terraform init
terraform plan -target=module.new_module
terraform apply -target=module.new_module
```

### Destroy and Recreate
```bash
terraform destroy
terraform apply
```

### Replace Single Resource
```bash
# Force replacement
terraform apply -replace=azurerm_api_management.main

# Or taint and apply (older method)
terraform taint azurerm_api_management.main
terraform apply
```

### Migrate State
```bash
# From local to remote
# 1. Configure backend in terraform.tf
# 2. Run:
terraform init -migrate-state
```

### Multi-Environment Deployment
```bash
# Development
terraform workspace new dev
terraform apply -var-file="dev.tfvars"

# Production
terraform workspace new prod
terraform apply -var-file="prod.tfvars"
```

## Useful Flags

### Plan Flags
- `-out=FILE` - Save plan to file
- `-target=RESOURCE` - Target specific resource
- `-var-file=FILE` - Use variable file
- `-destroy` - Create destroy plan
- `-detailed-exitcode` - Exit 2 if changes, 1 if error, 0 if no changes
- `-refresh=false` - Skip state refresh
- `-parallelism=n` - Limit parallel operations

### Apply Flags
- `-auto-approve` - Skip confirmation
- `-target=RESOURCE` - Target specific resource
- `-var-file=FILE` - Use variable file
- `-refresh-only` - Only refresh state
- `-replace=RESOURCE` - Force replacement
- `-parallelism=n` - Limit parallel operations
- `-lock-timeout=DURATION` - Override lock timeout

### State Flags
- `-lock=false` - Disable state locking
- `-state=PATH` - Path to state file

## Tips & Best Practices

1. **Always plan before apply**
   ```bash
   terraform plan -out=tfplan && terraform apply tfplan
   ```

2. **Use workspaces for environments**
   ```bash
   terraform workspace select $(ENVIRONMENT)
   ```

3. **Format before commit**
   ```bash
   terraform fmt -recursive
   ```

4. **Validate in CI/CD**
   ```bash
   terraform init -backend=false
   terraform validate
   terraform fmt -check
   ```

5. **Lock state file for remote backends**
   ```hcl
   backend "azurerm" {
     # ... configuration
     use_azuread_auth = true
   }
   ```

6. **Never commit sensitive files**
   - `terraform.tfvars`
   - `*.tfstate`
   - `*.tfstate.backup`
   - `.terraform/`

7. **Use remote state for teams**
   ```bash
   terraform init -backend-config="key=${ENV}.tfstate"
   ```

8. **Tag resources consistently**
   ```hcl
   tags = merge(var.common_tags, {
     Environment = var.environment
   })
   ```

## Getting Help

```bash
# Show help for command
terraform plan -help
terraform apply -help

# Show help for all commands
terraform -help

# Show version
terraform version

# Show providers
terraform providers
```

## Links

- [Terraform CLI Documentation](https://www.terraform.io/cli)
- [Azure Provider Documentation](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs)
- [Terraform Best Practices](https://www.terraform.io/docs/cloud/guides/recommended-practices)
- [Project Terraform Guide](TERRAFORM_GUIDE.md)

---

**Pro Tip:** Add commonly used commands as shell aliases:

```bash
# Add to ~/.bashrc or ~/.zshrc
alias tf='terraform'
alias tfi='terraform init'
alias tfp='terraform plan'
alias tfa='terraform apply'
alias tfo='terraform output'
alias tfd='terraform destroy'
alias tfw='terraform workspace'
```
