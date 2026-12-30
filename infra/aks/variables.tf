variable "subscription_id" {
  type        = string
  description = "Azure subscription ID for the staging resources."
}

variable "location" {
  type        = string
  description = "Azure region for the resource group and AKS cluster."
}

variable "admin_group_object_id" {
  type        = string
  description = "Microsoft Entra group object ID for cluster administrators."
}

variable "api_server_authorized_ip_ranges" {
  type        = list(string)
  description = "Public CIDR ranges permitted to reach the Kubernetes API."

  validation {
    condition = (
      length(var.api_server_authorized_ip_ranges) > 0 &&
      alltrue([for range in var.api_server_authorized_ip_ranges :
        can(cidrnetmask(range)) && !endswith(range, "/0")
      ])
    )
    error_message = "Provide at least one IPv4 CIDR range narrower than /0."
  }
}

variable "node_vm_size" {
  type        = string
  description = "VM SKU for the staging node. Confirm availability and quota in the selected region."
  default     = "Standard_D4s_v5"
}
