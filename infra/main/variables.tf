variable "location" {
  description = "Azure region for all resources"
  type        = string
  default     = "eastasia"
}

variable "acr_name" {
  description = "Globally unique registry name, letters and digits only"
  type        = string
  default     = "acrgoldenowlapp"
}
