variable "location" {
  description = "Azure region for the state storage"
  type        = string
  default     = "eastasia"
}

variable "storage_account_name" {
  description = "Globally unique name, 3-24 lowercase letters and digits"
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.storage_account_name))
    error_message = "Use 3-24 lowercase letters and digits only."
  }
}
