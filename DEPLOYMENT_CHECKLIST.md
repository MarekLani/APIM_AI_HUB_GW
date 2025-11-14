# Terraform Deployment Checklist

Use this checklist to ensure a smooth deployment of the Azure API Management infrastructure.

## Pre-Deployment

### Environment Setup
- [ ] Dev container is running (includes Terraform, Azure CLI, TFLint)
- [ ] Terraform is installed and accessible
  ```bash
  terraform version
  ```
- [ ] Azure CLI is installed and accessible
  ```bash
  az --version
  ```

### Azure Authentication
- [ ] Logged into Azure
  ```bash
  az login
  ```
- [ ] Correct subscription is selected
  ```bash
  az account show
  az account set --subscription "Your Subscription"
  ```
- [ ] Have necessary permissions:
  - [ ] Create Resource Groups
  - [ ] Create Virtual Networks
  - [ ] Create API Management instances
  - [ ] Create Private Endpoints
  - [ ] Create DNS Zones
  - [ ] Create Cognitive Services (if using FinOps)

### Configuration Files
- [ ] Copied `terraform.tfvars.example` to `terraform.tfvars`
  ```bash
  cp terraform.tfvars.example terraform.tfvars
  ```
- [ ] Updated `terraform.tfvars` with correct values:
  - [ ] `company_name` - Your company identifier
  - [ ] `apim_publisher_name` - Organization name
  - [ ] `apim_publisher_email` - Valid admin email
  - [ ] `location` - Azure region (e.g., "West Europe")
  - [ ] `environment` - Environment name (dev/test/prod)
  - [ ] `allowed_source_ip_ranges` - Your IP ranges (security!)
  - [ ] `apim_sku_name` - Appropriate SKU for your needs

### Optional Features Configuration
- [ ] **FinOps Framework** (if needed):
  - [ ] `ai_services_config` - AI Services configuration
  - [ ] `models_config` - Model deployments
  - [ ] `foundry_project_name` - Project name
  - [ ] `inference_api_type` - API type (AzureOpenAI/AzureAI/OpenAI)

- [ ] **MCP Integration** (if needed):
  - [ ] `mcp_enable = true`
  - [ ] `mcp_backend_url` - Your MCP server URL
  - [ ] `mcp_policy_file_path` - Policy file path (optional)

### Network Planning
- [ ] Verified IP address ranges don't conflict:
  - [ ] `vnet_address_space` - VNet CIDR (default: 10.0.0.0/16)
  - [ ] `apim_subnet_address_prefix` - APIM subnet (default: 10.0.1.0/24)
  - [ ] `private_endpoint_subnet_address_prefix` - PE subnet (default: 10.0.2.0/24)
  - [ ] `vm_subnet_address_prefix` - VM subnet (default: 10.0.3.0/24)

### Code Quality
- [ ] Formatted Terraform files
  ```bash
  terraform fmt -recursive
  ```
- [ ] No formatting issues
  ```bash
  terraform fmt -check -recursive
  ```
- [ ] (Optional) Ran TFLint
  ```bash
  tflint --init
  tflint
  ```

## Deployment Phase

### Initialization
- [ ] Initialized Terraform
  ```bash
  terraform init
  ```
- [ ] Providers downloaded successfully
- [ ] Modules downloaded successfully
- [ ] Backend initialized (if using remote state)

### Validation
- [ ] Configuration validated
  ```bash
  terraform validate
  ```
- [ ] No validation errors

### Planning
- [ ] Generated execution plan
  ```bash
  terraform plan -out=tfplan
  ```
- [ ] Reviewed plan output carefully:
  - [ ] Correct number of resources to create
  - [ ] No unexpected deletions
  - [ ] No unexpected replacements
  - [ ] Resource names are correct
  - [ ] Locations are correct
  - [ ] SKUs are correct
  - [ ] Network configurations are correct

### Cost Estimation
- [ ] Estimated monthly costs for:
  - [ ] API Management (varies by SKU)
  - [ ] Virtual Network (typically minimal)
  - [ ] Private DNS Zone (minimal)
  - [ ] AI Services (if enabled, varies by usage)
  - [ ] Log Analytics (if enabled, varies by ingestion)

### Apply
- [ ] Applied configuration
  ```bash
  terraform apply tfplan
  ```
- [ ] Waited for APIM deployment (30-45 minutes)
- [ ] All resources created successfully
- [ ] No errors in output

## Post-Deployment

### Verification
- [ ] Checked deployment outputs
  ```bash
  terraform output
  ```
- [ ] Verified key outputs:
  - [ ] `resource_group_name` - Resource group created
  - [ ] `apim_name` - APIM instance name
  - [ ] `apim_gateway_url` - Gateway URL
  - [ ] `apim_private_ip_addresses` - Private IPs assigned
  - [ ] `connection_info` - Connection details

### Azure Portal Verification
- [ ] Opened resource group in portal
  ```bash
  terraform output azure_portal_links
  ```
- [ ] Verified resources created:
  - [ ] Resource Group exists
  - [ ] Virtual Network with subnets
  - [ ] Network Security Groups
  - [ ] API Management instance (Standard v2)
  - [ ] Private Endpoints
  - [ ] Private DNS Zone (if enabled)
  - [ ] AI Services (if enabled)
  - [ ] Log Analytics Workspace (if enabled)
  - [ ] Application Insights (if enabled)

### APIM Configuration
- [ ] API Management is running
- [ ] Portal is accessible (from within VNet or via VPN)
- [ ] Gateway endpoint is accessible
- [ ] System-assigned identity is enabled

### Network Configuration
- [ ] Private endpoints are provisioned
- [ ] Private DNS records are created (if enabled)
- [ ] NSG rules are applied
- [ ] Can access APIM from allowed IP ranges

### FinOps Verification (if enabled)
- [ ] Log Analytics workspace is operational
- [ ] Application Insights is collecting data
- [ ] AI Services accounts are created
- [ ] Model deployments are successful
- [ ] Inference API is created in APIM
- [ ] Backends are configured
- [ ] Workbooks are available
- [ ] Alerts are configured
- [ ] Logic App is running

### MCP Verification (if enabled)
- [ ] MCP backend is configured
- [ ] MCP API is created
- [ ] API policy is applied
- [ ] Diagnostics are enabled (if logger configured)

### State Management
- [ ] State file is saved
  ```bash
  terraform state list
  ```
- [ ] State is backed up (if using local state)
- [ ] Remote state is configured (if applicable)
- [ ] State locking works (if remote backend)

### Documentation
- [ ] Noted important resource IDs
- [ ] Documented custom configurations
- [ ] Saved subscription keys (if created)
- [ ] Updated team documentation
- [ ] Created runbook for operations

### Security Review
- [ ] Verified IP restrictions are in place
- [ ] Confirmed no public access where not intended
- [ ] Checked managed identity permissions
- [ ] Verified NSG rules are correct
- [ ] Reviewed APIM policies
- [ ] Ensured secrets are not in version control

## Next Steps

### Immediate
- [ ] Configure DNS (if not using private DNS zone)
- [ ] Set up VPN/ExpressRoute (for private access)
- [ ] Configure custom domains (if needed)
- [ ] Import APIs into APIM
- [ ] Configure API policies
- [ ] Set up authentication

### Soon
- [ ] Create APIM products and subscriptions
- [ ] Configure rate limiting
- [ ] Set up monitoring and alerting
- [ ] Configure backup and disaster recovery
- [ ] Set up CI/CD pipeline
- [ ] Plan for scaling (if needed)

### Monitoring Setup
- [ ] Configure Application Insights
- [ ] Set up custom metrics
- [ ] Create dashboards
- [ ] Configure alert rules
- [ ] Set up log queries
- [ ] Enable diagnostic settings

### Cost Management (if FinOps enabled)
- [ ] Populate pricing data
  ```bash
  # Use data population notebook
  ```
- [ ] Configure subscription quotas
- [ ] Test alert triggers
- [ ] Verify Logic App automation
- [ ] Set up cost analysis workbooks

## Rollback Plan

If deployment fails or issues are found:

### Immediate Rollback
- [ ] Reviewed error messages
- [ ] Checked Terraform debug logs
  ```bash
  export TF_LOG=DEBUG
  terraform apply
  ```
- [ ] Attempted targeted fix
  ```bash
  terraform apply -target=<resource>
  ```

### Full Rollback
- [ ] Planned destroy
  ```bash
  terraform plan -destroy
  ```
- [ ] Destroyed resources
  ```bash
  terraform destroy
  ```
- [ ] Verified all resources removed
- [ ] Fixed configuration
- [ ] Re-deployed

## Maintenance Checklist

### Regular (Weekly)
- [ ] Check for configuration drift
  ```bash
  terraform plan -detailed-exitcode
  ```
- [ ] Review Azure costs
- [ ] Check APIM health
- [ ] Review logs for errors

### Monthly
- [ ] Review and update Terraform providers
  ```bash
  terraform init -upgrade
  ```
- [ ] Update AI models (if applicable)
- [ ] Review security configurations
- [ ] Update documentation

### Quarterly
- [ ] Review and optimize costs
- [ ] Update disaster recovery procedures
- [ ] Review access controls
- [ ] Plan capacity adjustments

## Troubleshooting

If issues occur, check:

- [ ] [Terraform Guide](TERRAFORM_GUIDE.md#troubleshooting)
- [ ] [Command Reference](TERRAFORM_COMMANDS.md)
- [ ] Terraform debug logs
- [ ] Azure Activity Log
- [ ] APIM diagnostic logs

Common issues:
- [ ] APIM deployment timeout (expected, wait and retry)
- [ ] Network conflicts (adjust IP ranges)
- [ ] Authentication errors (re-login to Azure)
- [ ] Resource quotas (check subscription limits)

## Team Handoff

When handing off to operations team:

- [ ] Shared access to remote state (if applicable)
- [ ] Documented all custom configurations
- [ ] Provided access to Azure subscription
- [ ] Explained network topology
- [ ] Documented monitoring setup
- [ ] Shared alert contact information
- [ ] Explained cost management (if FinOps)
- [ ] Provided runbooks for common operations

## Compliance & Audit

- [ ] Tagged all resources appropriately
- [ ] Documented deployed resources
- [ ] Saved deployment logs
- [ ] Reviewed security compliance
- [ ] Documented network architecture
- [ ] Created disaster recovery plan
- [ ] Documented access controls

## Sign-off

Deployment completed by: ________________
Date: ________________
Environment: ________________
Deployment duration: ________________
Issues encountered: ________________
Resolution: ________________

Approved by: ________________
Date: ________________

---

**Notes:**
- Keep this checklist updated as processes evolve
- Customize for your organization's requirements
- Use as basis for automation scripts
- Include in deployment documentation
