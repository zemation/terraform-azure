# terraform-azure

Terraform project for Azure — mirrors the structure and conventions of [terraform-aws](https://github.com/zemation/terraform-aws).

## What it provisions

A minimal Azure environment:

- **Resource Group** — parent container for all resources (no AWS equivalent)
- **Virtual Network** (`10.0.0.0/16`) with a public subnet (`10.0.1.0/24`)
- **Route Table** wired to the subnet for internet access
- **Network Security Group** — inbound 22/80/443, all outbound allowed
- **Public IP** — Standard SKU (Basic SKU is deprecated on new subscriptions)
- **Network Interface Card** — explicit NIC resource (Azure requires this; AWS handles it implicitly)
- **Linux VM** — Ubuntu 24.04 LTS, `Standard_D2as_v4`, `Standard_LRS` OS disk
- **User Assigned Managed Identity** + Reader role assignment (replaces AWS IAM Role + Instance Profile)
- **Remote state** in Azure Blob Storage with native lease-based locking (no DynamoDB needed)
- **cloud-init** bootstraps `sysinfo` on first boot

---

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

---

## Prerequisites

- [Azure CLI](https://docs.microsoft.com/en-us/cli/azure/install-azure-cli)
- [Terraform](https://developer.hashicorp.com/terraform/downloads) >= 1.5.0
- An RSA SSH key pair (see note below — Azure does not support ed25519)

---

## Getting started

### 1. Install Azure CLI (Rocky Linux / RHEL-based)

Do NOT use the `packages-microsoft-prod.rpm` method — it fails on Rocky 9/10 due to
version conflicts. Use the direct repo file method instead:

```bash
sudo rpm --import https://packages.microsoft.com/keys/microsoft.asc

sudo sh -c 'echo -e "[azure-cli]
name=Azure CLI
baseurl=https://packages.microsoft.com/yumrepos/azure-cli
enabled=1
gpgcheck=1
gpgkey=https://packages.microsoft.com/keys/microsoft.asc" > /etc/yum.repos.d/azure-cli.repo'

sudo dnf install -y azure-cli
```

If that installs an old el7 build (Python 3.6), use pip instead:

```bash
sudo dnf remove -y azure-cli
sudo rm /etc/yum.repos.d/azure-cli.repo
pip3 install --user azure-cli
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

### 2. Generate an RSA SSH key

Azure only supports RSA keys — ed25519 will be rejected at apply time.

```bash
ssh-keygen -t rsa -b 4096 -f ~/.ssh/id_rsa_azure
```

Update `terraform.tfvars` to point to the new key:

```
ssh_public_key_path = "~/.ssh/id_rsa_azure.pub"
```

### 3. Login to Azure

SAM runs the command, you complete the browser auth on any other machine:

```bash
az login --use-device-code --tenant <your-tenant-id>
```

Go to `https://microsoft.com/devicelogin`, enter the code, sign in. Leave the SAM
terminal running — do not Ctrl+C until the browser auth completes.

> Using `--tenant` is important. Without it the CLI may authenticate against the
> wrong tenant context and produce `SubscriptionNotFound` errors even though the
> subscription shows as Enabled in `az account list`.

Verify login:

```bash
az account show --output table
az account set --subscription "<subscription-id>"
```

### 4. Register the Microsoft.Storage provider

New Azure subscriptions don't have all resource providers registered by default.
`Microsoft.Storage` is required for the state backend and must be registered manually:

```bash
az provider register --namespace Microsoft.Storage

# Wait until this returns "Registered" (30-60 seconds)
az provider show --namespace Microsoft.Storage --query "registrationState"
```

### 5. Bootstrap state storage (one time only)

```bash
chmod +x bootstrap.sh
./bootstrap.sh
```

This creates the `rg-terraform-state` resource group, `zemationtfstate` storage
account, and `tfstate` blob container that Terraform uses for remote state.

### 6. Grant your user Storage Blob Data Contributor

The `azurerm` backend uses Azure AD auth for blob access. Your user needs the
`Storage Blob Data Contributor` role on the storage account or `terraform init`
will fail with a 403:

```bash
az role assignment create \
  --role "Storage Blob Data Contributor" \
  --assignee "$(az ad signed-in-user show --query id -o tsv)" \
  --scope "/subscriptions/<subscription-id>/resourceGroups/rg-terraform-state/providers/Microsoft.Storage/storageAccounts/zemationtfstate"
```

Wait 2-5 minutes for the role assignment to propagate before running `terraform init`.

### 7. Configure variables

```bash
cp terraform.tfvars.example terraform.tfvars
nano terraform.tfvars
```

### 8. Deploy

```bash
terraform init
terraform plan
terraform apply
```

### 9. Connect

```bash
ssh -i ~/.ssh/id_rsa_azure zemation@<public-ip>

# Or use the output directly
terraform output ssh_command
```

---

## VM size and region notes

Free tier `Standard_B1s` is frequently unavailable due to capacity restrictions on
new subscriptions. If you hit `SkuNotAvailable` errors:

- `eastus` and `eastus2` — B-series and newer Basv2 family have quota 0 on free accounts
- `canadacentral` — best availability for B-series and D-series on free accounts
- Use `Standard_D2as_v4` in `canadacentral` as a reliable fallback

Check what's available for your subscription in a region:

```bash
az vm list-skus --location canadacentral --resource-type virtualMachines --output table | grep "None"
```

---

## Day-to-day operations

### Stop the VM (pause billing, keep infrastructure)

```bash
az vm deallocate --resource-group rg-zemation --name zemation-vm
```

### Start the VM again

```bash
az vm start --resource-group rg-zemation --name zemation-vm
```

### Tear everything down

```bash
terraform destroy
```

---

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

## Key differences from AWS

- **Resource Group is required** — every Azure resource must live inside one; no AWS equivalent
- **NIC is explicit** — Azure requires a separate `azurerm_network_interface` resource; AWS handles it implicitly inside the EC2 resource
- **No AMI data source** — Azure uses an inline `source_image_reference` block (publisher/offer/sku/version)
- **Basic SKU public IPs are deprecated** — use `Standard` SKU; Basic is blocked on new subscriptions
- **State locking is free** — Azure Blob leases handle it natively; no DynamoDB equivalent needed
- **RSA keys only** — Azure does not support ed25519 SSH keys
- **Provider registration** — new subscriptions need `Microsoft.Storage` registered before the backend works
- **Role assignment propagation** — RBAC changes take 2-5 minutes to take effect after creation