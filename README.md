# terraform-azure

Terraform project for Azure — mirrors the structure and conventions of [terraform-aws](https://github.com/zemation/terraform-aws).

## What it provisions

A minimal, free-tier Azure environment:

- **Resource Group** — parent container for all resources (no AWS equivalent)
- **Virtual Network** (`10.0.0.0/16`) with a public subnet (`10.0.1.0/24`)
- **Route Table** wired to the subnet for internet access
- **Network Security Group** — inbound 22/80/443, all outbound allowed
- **Public IP** — Basic SKU (free-tier compatible)
- **Network Interface Card** — explicit NIC resource (Azure requires this; AWS handles it implicitly)
- **Linux VM** — Ubuntu 24.04 LTS, `Standard_B1s` (free tier), `Standard_LRS` OS disk
- **User Assigned Managed Identity** + Reader role assignment (replaces AWS IAM Role + Instance Profile)
- **Remote state** in Azure Blob Storage with native lease-based locking (no DynamoDB needed)
- **cloud-init** bootstraps `sysinfo` on first boot

## Free tier limits

| Resource | Free allowance |
|---|---|
| VM (Standard_B1s) | 750 hrs/month, 12 months |
| Managed disk (Standard_LRS 30GB) | 64 GB total, 12 months |
| Blob Storage (state) | 5 GB always free |
| Outbound data transfer | 15 GB/month |

> ⚠️ Keep the VM stopped when not using it to preserve your 750 free hours.
> `az vm deallocate --resource-group rg-zemation --name zemation-vm`

## File layout

| File | Purpose |
|---|---|
| `main.tf` | Provider, resource group, VNet, subnet, route table |
| `vm.tf` | Public IP, NIC, Linux VM |
| `security.tf` | Network Security Group + rules |
| `identity.tf` | User Assigned Managed Identity + role assignment |
| `variables.tf` | Input variables |
| `outputs.tf` | Outputs (IP, SSH command, IDs) |
| `backend.tf` | Azure Blob remote state config |
| `cloud-init.yaml` | First-boot provisioning script |
| `bootstrap.sh` | One-time script to create state storage prereqs |

## Getting started

### Prerequisites

- [Azure CLI](https://docs.microsoft.com/en-us/cli/azure/install-azure-cli)
- [Terraform](https://developer.hashicorp.com/terraform/downloads) >= 1.5.0
- An SSH key pair at `~/.ssh/id_rsa` / `id_rsa.pub`

### 1. Login and select subscription

```bash
az login
az account list --output table
az account set --subscription "<name or id>"
```

### 2. Bootstrap state storage (one time only)

```bash
chmod +x bootstrap.sh
./bootstrap.sh
```

### 3. Configure variables

```bash
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values
```

### 4. Deploy

```bash
terraform init
terraform plan
terraform apply
```

### 5. Connect

```bash
terraform output ssh_command
# e.g. ssh zemation@<public-ip>
```

### Stopping the VM (preserve free hours)

```bash
# Stop + deallocate (stops billing the compute)
az vm deallocate --resource-group rg-zemation --name zemation-vm

# Start again
az vm start --resource-group rg-zemation --name zemation-vm
```

### Tear down

```bash
terraform destroy
```

## AWS → Azure concept map

| AWS | Azure |
|---|---|
| VPC | Virtual Network (VNet) |
| Subnet | Subnet |
| Internet Gateway | Public IP (implicit routing) |
| Security Group | Network Security Group (NSG) |
| EC2 Instance | Linux Virtual Machine |
| AMI data source | `source_image_reference` block |
| Instance Profile | User Assigned Managed Identity |
| IAM Role | Managed Identity + Role Assignment |
| S3 (remote state) | Storage Account + Blob Container |
| DynamoDB (locking) | Native blob lease locking |
| Key Pair | `admin_ssh_key` block in VM resource |
# terraform-azure
