output "storage_account_name" {
  description = "Used in the backend configuration of infra/main"
  value       = azurerm_storage_account.tfstate.name
}
