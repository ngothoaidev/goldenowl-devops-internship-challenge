output "app_url" {
  description = "Public HTTPS address of the application"
  value       = "https://${azurerm_container_app.main.ingress[0].fqdn}"
}
