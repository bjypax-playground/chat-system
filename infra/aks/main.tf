terraform {
  required_version = ">= 1.17.0, < 2.0.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {}

  subscription_id                 = var.subscription_id
  resource_provider_registrations = "none"
  resource_providers_to_register = [
    "Microsoft.Compute",
    "Microsoft.ContainerService",
    "Microsoft.ManagedIdentity",
    "Microsoft.Network",
  ]
}

resource "azurerm_resource_group" "staging" {
  name     = "rg-chat-system-staging"
  location = var.location
}

resource "azurerm_kubernetes_cluster" "staging" {
  name                = "aks-chat-system-staging"
  location            = azurerm_resource_group.staging.location
  resource_group_name = azurerm_resource_group.staging.name
  dns_prefix          = "chat-system-staging"
  sku_tier            = "Free"

  local_account_disabled            = true
  role_based_access_control_enabled = true

  azure_active_directory_role_based_access_control {
    admin_group_object_ids = [var.admin_group_object_id]
  }

  api_server_access_profile {
    authorized_ip_ranges = var.api_server_authorized_ip_ranges
  }

  default_node_pool {
    name       = "system"
    node_count = 1
    vm_size    = var.node_vm_size
    os_sku     = "Ubuntu"
  }

  identity {
    type = "SystemAssigned"
  }
}

output "cluster_name" {
  value = azurerm_kubernetes_cluster.staging.name
}

output "resource_group_name" {
  value = azurerm_resource_group.staging.name
}
