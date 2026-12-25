output "app_url" {
  description = "Public HTTPS address of the application"
  value       = "https://${azurerm_container_app.main.ingress[0].fqdn}"
}

output "acr_login_server" {
  description = "Registry address used to tag and push images"
  value       = azurerm_container_registry.main.login_server
}

output "github_client_id" {
  description = "Client ID that GitHub Actions uses to sign in to Azure"
  value       = azurerm_user_assigned_identity.github.client_id
}
