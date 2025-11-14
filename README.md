# Azure API Management Private Setup with Terraform

This Terraform configuration deploys Azure API Management in Standard v2 tier with private networking setup, along with optional FinOps monitoring and MCP (Model Context Protocol) integration.

## 📚 Documentation

- **[Terraform Deployment Guide](TERRAFORM_GUIDE.md)** - Comprehensive guide for Terraform deployment, troubleshooting, and best practices
- **Main README** (this file) - Quick overview and getting started

## Architecture

The deployment creates:

### Core Infrastructure
- **Resource Group**: Container for all resources
- **Virtual Network**: Private network with three subnets
  - API Management subnet
  - Private endpoints subnet  
  - VM subnet (for testing/management)
- **Network Security Groups**: Security rules for subnets
- **API Management**: Standard v2 tier with private endpoint configuration
- **Private DNS Zone**: Custom DNS for private access
- **Managed Identity**: System-assigned identity for secure access to Azure services

### Optional: FinOps Framework Module
- **Log Analytics Workspace**: Centralized logging and monitoring
- **Application Insights**: Application performance monitoring
- **AI Services**: Azure AI Foundry accounts with model deployments
- **Inference API**: OpenAI-compatible API through APIM
- **Cost Monitoring**: Workbooks for cost analysis and tracking
- **Automated Alerts**: Subscription quota management and enforcement
- **Logic Apps**: Automated subscription state management

### Optional: MCP Module
- **MCP Server Integration**: Microsoft Learn MCP API through APIM
- **Backend Configuration**: APIM backend for MCP server
- **API Policies**: Rate limiting and tracing

## Prerequisites

All tools are pre-installed in the dev container:

1. **Terraform** >= 1.0 (automatically installed in dev container)
2. **Azure CLI**: For authentication (`az login`)
3. **TFLint**: For Terraform linting (included in dev container)
4. **Terragrunt**: For advanced orchestration (included in dev container)
5. **Python packages**: Install with `pip install -r requirements.txt`

### Azure Requirements
- Active Azure subscription with appropriate permissions
- Network planning: Review IP address ranges in `variables.tf`

## Quick Start

### 1. Start Dev Container

This project uses a dev container with all required tools pre-installed. In VS Code:

1. Install the "Dev Containers" extension
2. Press `F1` and select "Dev Containers: Reopen in Container"
3. Wait for the container to build (includes Terraform, Azure CLI, Python, etc.)

### 2. Authenticate with Azure

```bash
az login
az account set --subscription "Your Subscription Name"
```

### 3. Install Python Dependencies

```bash
pip install -r requirements.txt
```

### 4. Configure Variables

```bash
# Copy example configuration
cp terraform.tfvars.example terraform.tfvars

# Edit with your values
nano terraform.tfvars
```

Minimum required configuration:

```hcl
company_name         = "yourcompany"
apim_publisher_name  = "Your Organization"
apim_publisher_email = "admin@yourdomain.com"
allowed_source_ip_ranges = ["YOUR.IP.RANGE/24"]
```

### 4. Deploy

**Option A: Using Jupyter Notebook (Recommended for interactive deployment)**

Open `deploy_all.ipynb` in VS Code and run cells sequentially. The notebook:
- Uses the same `terraform.tfvars` configuration
- Provides interactive progress updates
- Includes data ingestion and testing steps
- Allows optional overrides without modifying the main config

**Option B: Using Terraform CLI**

```bash
# Initialize Terraform
terraform init

# Review deployment plan
terraform plan -out=tfplan

# Deploy infrastructure (takes 30-45 minutes for APIM)
terraform apply tfplan
```

### 5. Access Outputs

```bash
# View all outputs
terraform output

# View APIM gateway URL
terraform output apim_gateway_url

# View subscription keys (sensitive)
terraform output -json apim_subscriptions_info
```

## Configuration Options

### Basic Deployment (APIM Only)

Deploys core APIM infrastructure with private networking:

```hcl
# In terraform.tfvars
location            = "West Europe"
environment         = "dev"
company_name        = "mycompany"
apim_publisher_name  = "MyCompany"
apim_publisher_email = "admin@mycompany.com"
apim_sku_name       = "StandardV2_1"  # Options: StandardV2_1, StandardV2_2, StandardV2_4, StandardV2_8
```

### With FinOps Framework

Add AI Services and cost monitoring:

```hcl
# Enable AI Services
ai_services_config = [
  {
    name     = "aisvc-euwe"
    location = "westeurope"
  }
]

# Configure AI models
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
```

### With MCP Integration

Enable Microsoft Learn MCP server:

```hcl
mcp_enable       = true
mcp_backend_url  = "https://your-mcp-server.example.com"
```

For complete configuration options, see [TERRAFORM_GUIDE.md](TERRAFORM_GUIDE.md).

## Deployment

See the **[Terraform Deployment Guide](TERRAFORM_GUIDE.md)** for comprehensive deployment instructions, including:

- Detailed configuration options
- Multiple deployment scenarios
- Module-specific deployments
- Workspace management
- Remote state configuration
- CI/CD integration examples

### Basic Deployment Steps

1. **Initialize Terraform**:
   ```bash
   terraform init
   ```

2. **Validate Configuration**:
   ```bash
   terraform validate
   terraform fmt -check
   ```

3. **Plan Deployment**:
   ```bash
   terraform plan -out=tfplan
   ```

4. **Apply Configuration**:
   ```bash
   terraform apply tfplan
   ```

5. **View Results**:
   ```bash
   terraform output
   ```

## Post-Deployment

### Accessing API Management

Since this is a private setup, you'll need to access API Management from within the virtual network:

1. **Deploy a VM** in the VM subnet for management access
2. **Configure VPN/ExpressRoute** to your on-premises network
3. **Use Azure Bastion** for secure access to management VM

### DNS Configuration

If `enable_private_dns_zone = true` (default), private DNS records are automatically created:
- Gateway: `apim-{name}.azure-api.net`
- Portal: `apim-{name}.portal.azure-api.net`
- Management: `apim-{name}.management.azure-api.net`

### Connecting from On-Premises

To access from on-premises networks:
1. Configure VPN Gateway or ExpressRoute
2. Set up DNS forwarding for `azure-api.net` zone
3. Add private DNS zone link to connected networks

## Security Features

- **No Public Access**: `public_network_access_enabled = false`
- **Modern TLS**: Disabled weak ciphers and protocols
- **Network Security Groups**: Restrictive firewall rules
- **Managed Identity**: Secure authentication to Azure services
- **Private DNS**: Internal name resolution

## Monitoring and Management

Access these URLs from within the VNet or connected networks:
- **API Gateway**: `https://apim-{name}.azure-api.net`
- **Developer Portal**: `https://apim-{name}.portal.azure-api.net`
- **Management API**: `https://apim-{name}.management.azure-api.net`

## Cleanup

To remove all deployed resources:

```bash
# Review what will be destroyed
terraform plan -destroy

# Destroy all resources
terraform destroy

# Or auto-approve (use with caution)
terraform destroy -auto-approve
```

## Module Documentation

### FinOps Framework Module

**Purpose:** Cost management and monitoring for AI/LLM workloads through APIM

**Location:** `finops-framework/terraform/`

**Key Features:**
- Token-based cost tracking
- Automated subscription quota enforcement
- Cost analysis workbooks
- Real-time alerts and notifications
- AI model deployment management

**Usage:** Automatically included when `ai_services_config` is configured in `terraform.tfvars`

### MCP Module

**Purpose:** Integrate Microsoft Learn MCP API into APIM

**Location:** `mcp-from-api/terraform/`

**Key Features:**
- MCP-type API in APIM
- Backend configuration for MCP server
- Rate limiting and tracing policies
- Azure Monitor diagnostics

**Usage:** Enable with `mcp_enable = true` and provide `mcp_backend_url` in `terraform.tfvars`

## State Management

### Local State (Default)

State files are stored locally in `.terraform/` directory. **Do not commit** `terraform.tfstate` files.

### Remote State (Recommended for Teams)

Configure Azure Storage backend in `terraform.tf`:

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

Initialize:
```bash
terraform init -migrate-state
```

See [TERRAFORM_GUIDE.md](TERRAFORM_GUIDE.md#remote-state-management) for setup instructions.

## Workspaces for Multiple Environments

```bash
# Create environments
terraform workspace new dev
terraform workspace new prod

# Switch environment
terraform workspace select dev

# Deploy to current workspace
terraform apply
```

## Advanced Topics

For advanced configuration including:
- CI/CD pipeline integration (GitHub Actions, Azure DevOps)
- Drift detection and management
- Resource targeting and replacement
- State manipulation commands
- Security best practices
- Cost optimization strategies

See the comprehensive [Terraform Deployment Guide](TERRAFORM_GUIDE.md).

## Troubleshooting

For detailed troubleshooting, see [TERRAFORM_GUIDE.md](TERRAFORM_GUIDE.md#troubleshooting).

### Quick Fixes

**APIM Deployment Timeout**
```bash
# APIM takes 30-45 minutes; wait and retry if needed
terraform apply -refresh=true
```

**Authentication Issues**
```bash
az logout && az login
az account set --subscription "Your Subscription"
```

**Network Conflicts**
```hcl
# Adjust IP ranges in terraform.tfvars
vnet_address_space = ["10.1.0.0/16"]
apim_subnet_address_prefix = "10.1.1.0/24"
```

**State Issues**
```bash
# Refresh state
terraform apply -refresh-only

# Check drift
terraform plan -detailed-exitcode
```

## Cost Optimization

- Standard v2 pricing is based on capacity units
- Consider StandardV2_1 for development/testing
- Use higher SKUs (StandardV2_2, StandardV2_4, StandardV2_8) for production workloads

## Next Steps

1. Configure APIs and policies in API Management
2. Set up custom domains with SSL certificates
3. Configure authentication providers (Azure AD, OAuth)
4. Implement API versioning and lifecycle management
5. Set up monitoring and alerting
6. Enable FinOps Framework for cost management (if using AI services)
7. Integrate MCP servers (optional)

## Resources

- **[Terraform Deployment Guide](TERRAFORM_GUIDE.md)** - Comprehensive deployment documentation
- [Terraform Azure Provider](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs)
- [Azure API Management Documentation](https://learn.microsoft.com/en-us/azure/api-management/)
- [Azure AI Services](https://learn.microsoft.com/en-us/azure/ai-services/)
- [Model Context Protocol (MCP)](https://modelcontextprotocol.io/)

## Project Structure

```
.
├── main.tf                           # Main infrastructure (APIM, VNet, etc.)
├── variables.tf                      # Input variables
├── outputs.tf                        # Output values
├── terraform.tf                      # Provider configuration
├── terraform.tfvars.example          # Example configuration
├── README.md                         # This file
├── TERRAFORM_GUIDE.md                # Comprehensive Terraform guide
├── .devcontainer/
│   └── devcontainer.json            # Dev container with Terraform
├── finops-framework/
│   └── terraform/                   # FinOps module for cost management
│       ├── main.tf
│       ├── variables.tf
│       └── outputs.tf
└── mcp-from-api/
    └── terraform/                   # MCP integration module
        ├── main.tf
        ├── variables.tf
        └── outputs.tf
```

## Contributing

When contributing:
1. Use `terraform fmt` to format code
2. Run `terraform validate` before committing
3. Update documentation for configuration changes
4. Test in a separate workspace or subscription
5. Never commit `terraform.tfvars` or state files

## Support

For issues:
- **Terraform Issues:** [Terraform GitHub](https://github.com/hashicorp/terraform/issues)
- **Azure Provider:** [Azure Provider GitHub](https://github.com/hashicorp/terraform-provider-azurerm/issues)
- **Project Issues:** Open an issue in this repository
