resource "azurerm_container_app" "main" {
  name                         = "ca-goldenowl"
  resource_group_name          = azurerm_resource_group.main.name
  container_app_environment_id = azurerm_container_app_environment.main.id
  revision_mode                = "Single" # Express environments do not support multiple revisions
  workload_profile_name        = "Consumption"

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.app.id]
  }

  registry {
    server   = azurerm_container_registry.main.login_server
    identity = azurerm_user_assigned_identity.app.id
  }

  ingress {
    external_enabled = true
    target_port      = 8080
    transport        = "http"

    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }

  template {
    min_replicas = 1
    max_replicas = 3

    container {
      name   = "app"
      image  = "mcr.microsoft.com/dotnet/samples:aspnetapp" # placeholder, replaced by the CD pipeline
      cpu    = 0.25
      memory = "0.5Gi"

      env {
        name  = "PORT"
        value = "8080"
      }

      # TCP probes: Express does not report the scheme of HTTP probes, so
      # Terraform cannot manage them reliably. The CD smoke test covers HTTP.
      readiness_probe {
        transport = "TCP"
        port      = 8080
      }

      liveness_probe {
        transport = "TCP"
        port      = 8080
      }
    }

    http_scale_rule {
      name                = "http-concurrency"
      concurrent_requests = "20"
    }
  }

  # The app needs permission to pull before it uses the registry
  depends_on = [azurerm_role_assignment.app_pull]

  lifecycle {
    ignore_changes = [
      # Updated by the CD pipeline
      template[0].container[0].image,

      # Express environments do not return these values, so every plan
      # would show a change
      ingress[0].traffic_weight,
      template[0].cooldown_period_in_seconds,
      template[0].polling_interval_in_seconds,

      # Azure returns this ID with different letter case
      registry[0].identity,
    ]
  }
}
