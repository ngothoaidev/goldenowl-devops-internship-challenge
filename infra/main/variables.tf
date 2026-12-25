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

variable "github_subject_prefix" {
  description = "OIDC subject prefix of the GitHub repository, including its immutable IDs"
  type        = string
  default     = "repo:ngothoaidev@209250656/goldenowl-devops-internship-challenge@1509620341"
}
