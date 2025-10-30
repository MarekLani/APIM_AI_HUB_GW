# Azure API Management Private Setup with Terraform

This Terraform configuration deploys Azure API Management in Standard v2 tier with private networking setup.

## Architecture

The deployment creates:
- **Resource Group**: Container for all resources
- **Virtual Network**: Private network with three subnets
  - API Management subnet
  - Private endpoints subnet  
  - VM subnet (for testing/management)
- **Network Security Groups**: Security rules for subnets
- **API Management**: Standard v2 tier with internal virtual network configuration
- **Private DNS Zone**: Custom DNS for private access
- **Managed Identity**: System-assigned identity for secure access to Azure services

## Prerequisites

1. **Azure CLI**: Ensure you're logged in with `az login`
2. **Terraform**: Version >= 1.0 (you have v1.10.1 installed)
3. **Azure Subscription**: With appropriate permissions to create resources
4. **Network Planning**: Review and adjust IP address ranges in `variables.tf`

## Configuration

### Required Variables

Before deployment, update these variables in `variables.tf` or create a `terraform.tfvars` file:

```hcl
# terraform.tfvars
apim_publisher_name  = "Your Organization"
apim_publisher_email = "admin@yourdomain.com"
company_name         = "yourcompany"
location            = "West Europe"
environment         = "prod"

# Security: Restrict access to your IP ranges
allowed_source_ip_ranges = ["YOUR.IP.RANGE/24"]
```

### Optional Customizations

- **SKU**: Change `apim_sku_name` for different capacity (StandardV2_1, StandardV2_2, StandardV2_4, StandardV2_8)
- **Network Type**: Set `apim_virtual_network_type` to "External" for internet-accessible gateway
- **Address Spaces**: Adjust subnet ranges if they conflict with existing networks

## Deployment

1. **Initialize Terraform**:
   ```bash
   terraform init
   ```

2. **Validate Configuration**:
   ```bash
   terraform validate
   ```

3. **Plan Deployment**:
   ```bash
   terraform plan
   ```

4. **Apply Configuration**:
   ```bash
   terraform apply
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

To remove all resources:
```bash
terraform destroy
```

## Troubleshooting

### Common Issues

1. **Deployment Timeout**: API Management takes 30-45 minutes to deploy
2. **Network Conflicts**: Ensure subnet ranges don't overlap with existing networks
3. **Access Issues**: Verify you're connecting from within the VNet or connected network
4. **DNS Resolution**: Check private DNS zone configuration and links

### Validation

After deployment, check outputs for connection information:
```bash
terraform output connection_info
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