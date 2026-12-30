# AKS staging walkthrough

We used Terraform to create `rg-chat-system-staging` and `aks-chat-system-staging` in East US. Azure reported the cluster as **Succeeded / Running** with one Ubuntu `Standard_D4s_v6` worker in the `system` node pool. This walkthrough follows the commands and errors from that deployment.

Run the commands below from the repository root. The examples use `~/.local/bin/terraform`, where Terraform was installed for this lab.

## 1. Sign in and set the Terraform inputs

```sh
az login
az account set --subscription "<subscription-id>"
```

`az login` signs you in to Azure. `az account set` selects the subscription to work in. Use the same subscription ID in `infra/aks/terraform.tfvars`.

```hcl
subscription_id                 = "YOUR-SUBSCRIPTION-ID"
location                        = "eastus"
admin_group_object_id           = "YOUR-ENTRA-GROUP-OBJECT-ID"
api_server_authorized_ip_ranges = ["YOUR-PUBLIC-IP/32"]
node_vm_size                    = "Standard_D4s_v6"
```

The Entra group controls who can administer Kubernetes. The IP range controls which networks can reach its API. The node size shown here is the final choice after the quota check in step 4. Keep `terraform.tfvars`, state, and saved plans local. Git ignores all three.

## 2. Initialize and validate Terraform

```sh
~/.local/bin/terraform -chdir=infra/aks init
~/.local/bin/terraform -chdir=infra/aks validate
```

`init` installs the AzureRM provider selected in `.terraform.lock.hcl`. `validate` checks the Terraform configuration and provider schema. Provisioning depends on Azure permissions, quota, and capacity, which Azure checks separately.

## 3. Preview the changes and apply the plan

```sh
~/.local/bin/terraform -chdir=infra/aks plan -out=staging.tfplan
~/.local/bin/terraform -chdir=infra/aks apply staging.tfplan
```

`plan` showed two additions and saved them in `infra/aks/staging.tfplan`. The resource group and cluster appear in Azure only when the plan is applied. Review a saved plan before running `apply`, which starts provisioning immediately and can incur charges for the VM and associated resources.

The first apply created the resource group, then Azure rejected the cluster request with `MissingSubscriptionRegistration`. We updated `main.tf` so AzureRM registers `Microsoft.ContainerService`, `Microsoft.Compute`, `Microsoft.ManagedIdentity`, and `Microsoft.Network` during provider initialization. The Azure identity running Terraform needs permission to register those providers at subscription scope.

## 4. Diagnose the VM quota error

```sh
az vm list-usage --location eastus \
  --query "[?name.value=='standardDSv5Family' || name.value=='cores'].{Quota:name.localizedValue,Used:currentValue,Limit:limit}" \
  -o table
az vm list-usage --location eastus -o table
```

The first command showed **0 of 10 vCPUs used regionally** and **0 of 0 available in the DSv5 family**. Azure checks both quotas. The default `Standard_D4s_v5` node needed 4 DSv5 vCPUs, so the next apply failed with `ErrCode_InsufficientVCPUQuota`. The full quota list showed that DSv6 had room.

To check whether the replacement SKU has any restrictions for the subscription, run:

```sh
az vm list-skus --location eastus --resource-type virtualMachines \
  --size Standard_D4s_v6 --all -o table
```

We set `node_vm_size = "Standard_D4s_v6"` in `terraform.tfvars` and ran the plan and apply commands from step 3 again. The new plan proposed adding only the cluster because Terraform had already recorded the resource group. A fresh plan includes the VM change and uses the latest state.

## 5. Verify the result in Azure

```sh
az aks show --resource-group rg-chat-system-staging \
  --name aks-chat-system-staging \
  --query '{State:provisioningState,Power:powerState.code,Region:location,Pools:agentPoolProfiles[].{Name:name,Nodes:count,Size:vmSize}}' \
  -o json
```

`az aks show` reads Azure's actual cluster state. It confirmed `Succeeded`, `Running`, `eastus`, and one `Standard_D4s_v6` node. The next exercise is to connect `kubectl` to AKS, then install Argo CD and verify chat through a port forward.
