# 🚀 Terraform Quick Start

Get your Azure API Management infrastructure deployed in minutes!

## Prerequisites Checklist

Before you begin, ensure you have:

- [ ] Azure subscription
- [ ] VS Code with Dev Containers extension
- [ ] This repository cloned locally

That's it! The dev container includes everything else (Terraform, Azure CLI, etc.).

## 5-Minute Deployment

### Step 1: Start Dev Container (1 min)

1. Open this repository in VS Code
2. Press `F1` and select **"Dev Containers: Reopen in Container"**
3. Wait for container to build (first time only)

### Step 2: Authenticate with Azure (1 min)

```bash
az login
az account set --subscription "Your Subscription Name"
```

### Step 3: Configure (2 min)

```bash
# Copy example configuration
cp terraform.tfvars.example terraform.tfvars

# Edit with your values (minimum required)
nano terraform.tfvars
```

**Required values to change:**
```hcl
company_name         = "mycompany"          # Your company name
apim_publisher_name  = "My Company"         # Your organization
apim_publisher_email = "admin@company.com"  # Your admin email
allowed_source_ip_ranges = ["1.2.3.4/32"]  # Your IP (IMPORTANT!)
```

Save and exit (`Ctrl+X`, then `Y`, then `Enter`)

### Step 4: Deploy! (45 min)

```bash
# Initialize
terraform init

# Plan
terraform plan -out=tfplan

# Deploy
terraform apply tfplan
```

**Note:** API Management takes 30-45 minutes to deploy. This is normal! ☕

### Step 5: Get Outputs

```bash
terraform output
```

Save the `apim_gateway_url` and other important values.

## That's It! 🎉

You now have:
- ✅ Azure API Management (Standard v2)
- ✅ Private Virtual Network
- ✅ Private Endpoints
- ✅ Network Security Groups
- ✅ Private DNS Zone
- ✅ Managed Identity

## What's Next?

### Immediate Next Steps
1. Note your APIM Gateway URL
2. Set up VPN/ExpressRoute for private access
3. Import your first API

### Configure Optional Features

#### Enable AI Services (FinOps Framework)

Edit `terraform.tfvars`:
```hcl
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
```

Apply changes:
```bash
terraform plan -out=tfplan
terraform apply tfplan
```

#### Enable MCP Integration

Edit `terraform.tfvars`:
```hcl
mcp_enable       = true
mcp_backend_url  = "https://your-mcp-server.example.com"
```

Apply changes:
```bash
terraform plan -out=tfplan
terraform apply tfplan
```

## Common Commands

### View Everything
```bash
terraform output
```

### View Specific Output
```bash
terraform output apim_gateway_url
```

### Check for Changes
```bash
terraform plan
```

### Update Infrastructure
```bash
terraform plan -out=tfplan
terraform apply tfplan
```

### Destroy Everything (⚠️ Careful!)
```bash
terraform destroy
```

## Troubleshooting

### "terraform: command not found"
**Solution:** Rebuild the dev container
1. Press `F1`
2. Select "Dev Containers: Rebuild Container"

### "Error: authentication failed"
**Solution:** Re-login to Azure
```bash
az logout
az login
az account set --subscription "Your Subscription"
```

### "Error: subnet address space conflicts"
**Solution:** Change IP ranges in `terraform.tfvars`
```hcl
vnet_address_space = ["10.1.0.0/16"]
apim_subnet_address_prefix = "10.1.1.0/24"
private_endpoint_subnet_address_prefix = "10.1.2.0/24"
vm_subnet_address_prefix = "10.1.3.0/24"
```

### "Error: APIM deployment timeout"
**Solution:** This is normal! APIM takes 30-45 minutes. Wait and retry if needed:
```bash
terraform apply -refresh=true
```

### Other Issues?
See [TERRAFORM_GUIDE.md](TERRAFORM_GUIDE.md#troubleshooting) for detailed troubleshooting.

## VS Code Shortcuts

Instead of typing commands, use VS Code tasks:

1. Press `Ctrl+Shift+P` (or `Cmd+Shift+P` on Mac)
2. Type "Tasks: Run Task"
3. Select from:
   - **Terraform: Init** - Initialize Terraform
   - **Terraform: Validate** - Validate configuration
   - **Terraform: Plan** - Create execution plan
   - **Terraform: Apply** - Apply changes
   - **Terraform: Output** - Show outputs
   - And more...

Or press `Ctrl+Shift+B` (or `Cmd+Shift+B`) for the default build task (Init → Validate → Plan).

## Configuration Options

### SKU Selection

Choose based on your needs:

| SKU | Capacity Units | Use Case | Monthly Cost (est.) |
|-----|----------------|----------|---------------------|
| StandardV2_1 | 1 | Development/Testing | ~$750 |
| StandardV2_2 | 2 | Small Production | ~$1,500 |
| StandardV2_4 | 4 | Medium Production | ~$3,000 |
| StandardV2_8 | 8 | Large Production | ~$6,000 |

Set in `terraform.tfvars`:
```hcl
apim_sku_name = "StandardV2_1"  # Change as needed
```

### Network Configuration

Default IP ranges:
- VNet: `10.0.0.0/16`
- APIM Subnet: `10.0.1.0/24`
- Private Endpoints: `10.0.2.0/24`
- VM Subnet: `10.0.3.0/24`

Change in `terraform.tfvars` if these conflict with your network.

### Security

**⚠️ IMPORTANT:** Change this from the default!
```hcl
allowed_source_ip_ranges = ["YOUR.IP.ADDRESS/32"]
```

Find your IP: https://whatismyipaddress.com/

For multiple IPs or ranges:
```hcl
allowed_source_ip_ranges = [
  "1.2.3.4/32",
  "5.6.7.0/24"
]
```

## Project Structure Overview

```
.
├── main.tf                    # Core infrastructure
├── variables.tf               # Configuration options
├── outputs.tf                 # What you get back
├── terraform.tfvars           # Your values (create this)
├── terraform.tfvars.example   # Template
└── modules/
    ├── finops-framework/      # AI cost management (optional)
    └── mcp-from-api/          # MCP integration (optional)
```

## Documentation

- **Getting Started:** You're reading it! 🎉
- **Detailed Guide:** [TERRAFORM_GUIDE.md](TERRAFORM_GUIDE.md)
- **Command Reference:** [TERRAFORM_COMMANDS.md](TERRAFORM_COMMANDS.md)
- **Deployment Checklist:** [DEPLOYMENT_CHECKLIST.md](DEPLOYMENT_CHECKLIST.md)
- **Overview:** [TERRAFORM_SUPPORT.md](TERRAFORM_SUPPORT.md)

## Need Help?

1. **Quick questions:** Check [TERRAFORM_COMMANDS.md](TERRAFORM_COMMANDS.md)
2. **Troubleshooting:** See [TERRAFORM_GUIDE.md](TERRAFORM_GUIDE.md#troubleshooting)
3. **Detailed info:** Read [TERRAFORM_GUIDE.md](TERRAFORM_GUIDE.md)
4. **Issues:** Open an issue in this repository

## Cost Estimate

Rough monthly costs (USD):

### Basic Deployment (APIM Only)
- API Management StandardV2_1: ~$750
- Virtual Network: ~$5
- Private DNS Zone: ~$1
- **Total: ~$756/month**

### With FinOps Framework (Add)
- Log Analytics: ~$100-500 (varies by ingestion)
- Application Insights: ~$50-200 (varies by usage)
- AI Services: Varies by model and usage
- **Additional: ~$150-700+/month**

Actual costs depend on:
- SKU selected
- Data ingestion rates
- AI model usage
- Region selected

## Pro Tips

### Tip 1: Use Workspaces for Environments
```bash
terraform workspace new dev
terraform workspace new prod
terraform workspace select dev
```

### Tip 2: Save Plans
```bash
terraform plan -out=tfplan
# Review the plan
terraform apply tfplan  # No re-planning
```

### Tip 3: Format Before Commit
```bash
terraform fmt -recursive
```

### Tip 4: Use Remote State for Teams
See [TERRAFORM_GUIDE.md](TERRAFORM_GUIDE.md#remote-state-management)

### Tip 5: Tag Everything
```hcl
tags = {
  Environment = "Production"
  CostCenter  = "Engineering"
  Project     = "API Gateway"
  Owner       = "Platform Team"
}
```

## Ready to Deploy?

1. ✅ Dev container running
2. ✅ Azure authenticated
3. ✅ `terraform.tfvars` configured
4. ✅ IP ranges don't conflict
5. ✅ Security settings reviewed

Then run:
```bash
terraform init
terraform plan -out=tfplan
terraform apply tfplan
```

**Go grab a coffee ☕ - this will take about 45 minutes!**

---

**Happy Terraforming! 🚀**

Questions? Check the [comprehensive guide](TERRAFORM_GUIDE.md) or open an issue.
