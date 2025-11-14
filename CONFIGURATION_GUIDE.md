# Configuration Guide

This guide explains all configuration options available in `terraform.tfvars`.

## Overview

All configuration is centralized in `terraform.tfvars` for easy management. The file is organized into logical sections with clear comments explaining each option.

## Configuration Sections

### 1. Azure Authentication

```hcl
subscription_id = "your-subscription-id"
tenant_id       = "your-tenant-id"
```

**When to set:**
- Required if you have multiple subscriptions
- Required for CI/CD pipelines
- Optional if using Azure CLI with default subscription

**How to find:**
```bash
az account show
```

### 2. Basic Configuration

```hcl
location     = "West Europe"
environment  = "dev"
project_name = "apim"
company_name = "MyCompany"
```

**location:** Azure region for all resources
- Common values: "West Europe", "East US", "Southeast Asia"
- Affects: All resources will be in this region
- Cost consideration: Pricing varies by region

**environment:** Environment identifier
- Common values: "dev", "test", "staging", "prod"
- Used in: Resource naming and tagging
- Best practice: Use separate subscriptions or workspaces per environment

**project_name:** Project identifier
- Used in: Resource naming (e.g., rg-MyCompany-apim-dev-abc123)
- Keep short: Resource names have length limits
- Lowercase recommended: Some Azure resources require lowercase

**company_name:** Company identifier
- Used in: Resource naming and organization
- Must be unique: Combined with project_name for resource names

### 3. API Management Configuration

```hcl
apim_publisher_name  = "Your Organization"
apim_publisher_email = "admin@yourcompany.com"
apim_sku_name        = "StandardV2_1"
```

**apim_publisher_name:** Organization name displayed in APIM
- Visible in: Developer portal, API documentation
- Can be changed: Update anytime without redeployment

**apim_publisher_email:** Contact email for APIM
- Used for: Admin notifications, support requests
- Must be valid: Azure validates format

**apim_sku_name:** APIM capacity level
- Options:
  - `StandardV2_1`: 1 unit, ~$750/month, suitable for dev/test
  - `StandardV2_2`: 2 units, ~$1,500/month, small production
  - `StandardV2_4`: 4 units, ~$3,000/month, medium production
  - `StandardV2_8`: 8 units, ~$6,000/month, large production
- **Important:** Changing SKU requires APIM recreation (downtime!)
- Start small: Scale up as needed

### 4. Networking Configuration

```hcl
vnet_address_space                     = ["10.0.0.0/16"]
apim_subnet_address_prefix             = "10.0.1.0/24"
private_endpoint_subnet_address_prefix = "10.0.2.0/24"
vm_subnet_address_prefix               = "10.0.3.0/24"
enable_private_dns_zone                = true
```

**vnet_address_space:** Virtual Network CIDR range
- Must not overlap: Check existing networks in your subscription
- Size appropriately: /16 gives 65,536 IPs (usually plenty)
- Can add more: Multiple CIDR blocks supported (list)

**Subnet ranges:**
- Must be within vnet_address_space
- Must not overlap each other
- Size guidelines:
  - APIM subnet: /24 (256 IPs) recommended
  - Private Endpoints: /24 (one IP per endpoint)
  - VM subnet: /24 (for management/testing VMs)

**enable_private_dns_zone:**
- `true`: Automatically creates private DNS zone for internal name resolution
- `false`: Manual DNS configuration required
- Recommended: `true` for ease of use

### 5. Security Configuration

```hcl
allowed_source_ip_ranges = ["YOUR.IP.ADDRESS/32"]
```

**⚠️ CRITICAL SECURITY SETTING**

Controls NSG rules for accessing APIM gateway:
- Format: List of CIDR ranges
- Example: `["203.0.113.0/24", "198.51.100.5/32"]`
- **Never use `0.0.0.0/0` in production!**
- Find your IP: https://whatismyipaddress.com/

Common configurations:
```hcl
# Single IP
allowed_source_ip_ranges = ["203.0.113.5/32"]

# Office network
allowed_source_ip_ranges = ["203.0.113.0/24"]

# Multiple locations
allowed_source_ip_ranges = [
  "203.0.113.0/24",    # Office 1
  "198.51.100.0/24",   # Office 2
  "192.0.2.10/32"      # VPN gateway
]

# Development only (NOT for production!)
allowed_source_ip_ranges = ["0.0.0.0/0"]
```

### 6. AI Foundry Configuration

```hcl
ai_services_config = [
  {
    name     = "aisvc-euwe"
    location = "westeurope"
    priority = 1      # Optional
    weight   = 100    # Optional
  }
]
```

**Enable AI Services:** Configure one or more AIServices accounts
**Disable AI Services:** Set to empty list `[]`

**Single Account Example:**
```hcl
ai_services_config = [
  {
    name     = "foundry1"
    location = "swedencentral"
  }
]
```

**Multi-Account Load Balancing:**
```hcl
ai_services_config = [
  {
    name     = "aisvc-euwe"
    location = "westeurope"
    priority = 1      # Primary (lower = higher priority)
    weight   = 100    # More weight = more traffic
  },
  {
    name     = "aisvc-usea"
    location = "eastus"
    priority = 2      # Fallback
    weight   = 50
  }
]
```

**Fields:**
- `name`: Unique identifier (will have suffix appended)
- `location`: Azure region (can differ from main location)
- `priority`: (Optional) Lower number = higher priority
- `weight`: (Optional) Traffic distribution (higher = more traffic)

### 7. Model Configuration

```hcl
models_config = [
  {
    aiservice = "aisvc-euwe"     # Must match ai_services_config.name
    name      = "gpt-4o-mini"
    publisher = "OpenAI"
    version   = "2024-10-01"
    sku       = "Standard"       # or "GlobalStandard"
    capacity  = 1                # TPM in thousands
  }
]
```

**Fields:**
- `aiservice`: Must match `ai_services_config.name`
- `name`: Model deployment name
- `publisher`: Model publisher (e.g., "OpenAI", "Meta")
- `version`: Model version
- `sku`: "Standard" (regional) or "GlobalStandard" (global routing)
- `capacity`: Tokens per minute (in thousands)

**Multiple Models Example:**
```hcl
models_config = [
  {
    aiservice = "foundry1"
    name      = "gpt-4o-mini"
    publisher = "OpenAI"
    version   = "2024-07-18"
    sku       = "GlobalStandard"
    capacity  = 20
  },
  {
    aiservice = "foundry1"
    name      = "gpt-4o"
    publisher = "OpenAI"
    version   = "2024-08-06"
    sku       = "GlobalStandard"
    capacity  = 10
  }
]
```

### 8. Inference API Configuration

```hcl
foundry_project_name  = "apim"
inference_api_type    = "AzureOpenAI"
inference_api_path    = "inference"
inference_api_version = "2025-03-01-preview"
```

**foundry_project_name:** AI Foundry project identifier
- Used in: AI Services project creation
- Default: "default" or match your project_name

**inference_api_type:** API specification type
- Options:
  - `"AzureOpenAI"`: Azure OpenAI compatible API
  - `"AzureAI"`: Azure AI Foundry API
  - `"OpenAI"`: OpenAI compatible API
- Affects: OpenAPI spec used for APIM API

**inference_api_path:** API path in APIM
- Example: `https://apim-url/inference/openai/...`
- Must be unique: Cannot conflict with other APIM APIs
- URL safe: No spaces or special characters

**inference_api_version:** API version header
- Passed to backend: Controls API behavior
- Check documentation: Azure updates versions regularly

### 9. Circuit Breaker Configuration

```hcl
configure_circuit_breaker = false
```

**When enabled:** Automatically fails over when backend returns 429 (rate limit)
- `true`: Enable circuit breaker for high availability
- `false`: No automatic failover

**Configuration:**
- Trip duration: 1 minute
- Failure condition: 1 failure within 5 minutes
- Status codes: 429 (rate limit)

**Use when:**
- You have multiple AI Services accounts
- High availability is critical
- Want automatic failover on rate limits

### 10. Products & Subscriptions

```hcl
apim_products = [
  {
    name         = "platinum"
    display_name = "Platinum Product"
    tpm          = 2000  # Tokens per minute
  }
]

apim_subscriptions = [
  {
    name         = "subscription1"
    display_name = "Subscription 1"
    product      = "platinum"  # Must match product name
  }
]
```

**Products:** Define API product tiers with rate limits
- `name`: Unique identifier (URL-safe)
- `display_name`: User-facing name
- `tpm`: Tokens per minute rate limit

**Subscriptions:** Create API subscriptions
- `name`: Unique identifier
- `display_name`: User-facing name
- `product`: Must match a product name

**Example Tiering:**
```hcl
apim_products = [
  { name = "free",     display_name = "Free Tier",     tpm = 100   },
  { name = "basic",    display_name = "Basic Tier",    tpm = 500   },
  { name = "premium",  display_name = "Premium Tier",  tpm = 2000  },
  { name = "enterprise", display_name = "Enterprise", tpm = 10000 }
]
```

### 11. FinOps Framework

```hcl
workbooks_enabled = true
alerts_enabled    = true
```

**workbooks_enabled:** Azure Monitor workbooks
- `true`: Creates cost analysis and insights workbooks
- `false`: No workbooks created
- Includes: Cost tracking, usage analysis, model metrics

**alerts_enabled:** Automated subscription management
- `true`: Creates alerts and Logic App for quota enforcement
- `false`: No automated management
- Features: Auto suspend/activate based on usage

### 12. MCP Configuration

```hcl
mcp_enable              = false
mcp_backend_url         = "https://mcp-server.example.com"
mcp_backend_name        = "ms-learn-backend"
mcp_api_name            = "ms-learn-mcp"
mcp_api_path            = "ms-learn-mcp"
mcp_policy_file_path    = ""
```

**mcp_enable:** Enable MCP integration
- `false`: Skip MCP deployment
- `true`: Deploy MCP API (requires mcp_backend_url)

**mcp_backend_url:** MCP server endpoint
- Required when mcp_enable = true
- Must be HTTPS
- Must be accessible from Azure

**Other MCP fields:**
- `mcp_backend_name`: APIM backend resource name
- `mcp_api_name`: APIM API resource name
- `mcp_api_path`: API path segment in APIM
- `mcp_policy_file_path`: Custom policy XML (optional)

## Configuration Validation

### Check Configuration

```bash
# Format check
terraform fmt -check

# Validate syntax
terraform validate

# Preview changes
terraform plan
```

### Common Validation Errors

**Error: Invalid CIDR range**
```
Solution: Ensure all subnet ranges are within vnet_address_space
```

**Error: Overlapping subnets**
```
Solution: Adjust subnet ranges so they don't overlap
```

**Error: Invalid SKU**
```
Solution: Use StandardV2_1, StandardV2_2, StandardV2_4, or StandardV2_8
```

**Error: Product not found in subscription**
```
Solution: Ensure subscription.product matches apim_products.name
```

## Deployment Scenarios

### Scenario 1: APIM Only

```hcl
ai_services_config = []
models_config      = []
mcp_enable         = false
```

**Cost:** ~$756/month (APIM + networking)
**Use for:** API gateway without AI features

### Scenario 2: APIM + AI Services

```hcl
ai_services_config = [...]  # Configure
models_config      = [...]  # Configure
mcp_enable         = false
```

**Cost:** ~$756 + AI usage (pay per use)
**Use for:** AI inference through APIM with cost management

### Scenario 3: APIM + MCP

```hcl
ai_services_config = []
models_config      = []
mcp_enable         = true
mcp_backend_url    = "https://..."
```

**Cost:** ~$756/month (APIM + networking)
**Use for:** MCP protocol gateway

### Scenario 4: Full Stack

```hcl
ai_services_config = [...]
models_config      = [...]
mcp_enable         = true
mcp_backend_url    = "https://..."
```

**Cost:** ~$756 + AI usage
**Use for:** Complete API management with AI and MCP

## Best Practices

### Security
1. ✅ Always restrict `allowed_source_ip_ranges`
2. ✅ Use private endpoints (default configuration)
3. ✅ Enable managed identities (default)
4. ✅ Never commit `terraform.tfvars` to public repos

### Cost Optimization
1. ✅ Start with `StandardV2_1` for dev/test
2. ✅ Use `GlobalStandard` SKU for models (better routing)
3. ✅ Enable workbooks to track AI costs
4. ✅ Set appropriate TPM limits on products

### Networking
1. ✅ Plan IP ranges to avoid conflicts
2. ✅ Use `/16` for VNet (room to grow)
3. ✅ Use `/24` for subnets (256 IPs each)
4. ✅ Enable private DNS zone (easier management)

### AI Services
1. ✅ Start with one account, add more for scale
2. ✅ Deploy models in same region as APIM initially
3. ✅ Use multi-region for high availability
4. ✅ Monitor usage through workbooks

### Development Workflow
1. ✅ Use workspaces for different environments
2. ✅ Plan before applying
3. ✅ Review outputs after deployment
4. ✅ Tag resources consistently

## Troubleshooting Configuration

### IP Range Conflicts

**Problem:** "Subnet address space conflicts with existing subnet"

**Solution:**
```hcl
# Change all IP ranges to unused space
vnet_address_space = ["10.1.0.0/16"]
apim_subnet_address_prefix = "10.1.1.0/24"
private_endpoint_subnet_address_prefix = "10.1.2.0/24"
vm_subnet_address_prefix = "10.1.3.0/24"
```

### Invalid Product Reference

**Problem:** Subscription references non-existent product

**Solution:**
```hcl
# Ensure product name matches
apim_products = [
  { name = "gold", display_name = "Gold", tpm = 1000 }
]

apim_subscriptions = [
  { name = "sub1", display_name = "Sub 1", product = "gold" }  # Must match!
]
```

### Model Deployment Fails

**Problem:** Model not available in region

**Solution:**
- Check model availability by region
- Use GlobalStandard SKU if available
- Try different region

## Configuration Examples

See `terraform.tfvars.example` for complete examples of all scenarios.

## Getting Help

- **Configuration questions:** This guide
- **Deployment issues:** [TERRAFORM_GUIDE.md](TERRAFORM_GUIDE.md)
- **Command reference:** [TERRAFORM_COMMANDS.md](TERRAFORM_COMMANDS.md)
- **Quick start:** [QUICK_START.md](QUICK_START.md)

---

**Need help?** Open an issue or check the comprehensive guides.
