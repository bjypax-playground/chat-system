# AKS staging

Terraform manages the staging resource group and AKS cluster. The cluster uses one Ubuntu worker node for Kubernetes system Pods, Argo CD, the chat app, and its smoke-test Job. The AKS Free tier covers the control plane. The VM and associated Azure resources can incur charges.

## Configure the subscription and region

Sign in with `az login` and select the staging subscription. The signed-in identity needs permission to register resource providers at subscription scope. AzureRM registers `Microsoft.ContainerService`, `Microsoft.Compute`, `Microsoft.Network`, and `Microsoft.ManagedIdentity` when it initializes.

Create a Git-ignored `terraform.tfvars` in this directory. Use the subscription ID, the Microsoft Entra admin group's object ID, and the public IPv4 address you use to reach the Kubernetes API. The region and VM size below reflect the current staging exercise.

```hcl
subscription_id                 = "YOUR-SUBSCRIPTION-ID"
location                        = "eastus"
admin_group_object_id           = "YOUR-ENTRA-GROUP-OBJECT-ID"
api_server_authorized_ip_ranges = ["YOUR-PUBLIC-IP/32"]
node_vm_size                    = "Standard_D4s_v6"
```

## Check VM quota and availability

Azure checks both total regional vCPU quota and the quota for the node's VM family. In the staging subscription, East US had room in the regional quota but zero DSv5 quota, so the first AKS apply could not allocate the default `Standard_D4s_v5` node. The staging exercise selects `Standard_D4s_v6` through the local override above. It also needs 4 vCPUs, using the DSv6 family quota.

```sh
az vm list-usage --location eastus -o table
az vm list-skus --location eastus --resource-type virtualMachines \
  --size Standard_D4s_v6 --all -o table
```

Check that both the regional and DSv6 family quotas have at least 4 vCPUs available and that the SKU has no restriction for the intended location. Azure checks actual capacity during provisioning.

## Plan and provision

From this directory, run:

```sh
terraform init
terraform validate
terraform plan -out=staging.tfplan
```

Review the region, node size, and resource changes. For the current lab, the resource group already exists, so expect one addition for the AKS cluster and zero deletions. A fresh environment plans two additions. When ready to provision, run `terraform apply staging.tfplan`.

This lab uses local Terraform state. Keep the state, saved plan, and input values out of Git. Set up a shared remote backend before collaborating on this environment.

After provisioning, connect `kubectl` using the AKS context, install Argo CD, and apply the chat Application. Use a port forward to verify the staging app and check that its PostSync smoke test passes.
