resource "azurerm_resource_group" "tfstate" {
  name     = "rg-goldenowl-tfstate"
  location = var.location
}

# Network access stays open because Terraform runs from machines without a fixed
# IP address. Reading the state still requires Azure credentials, and anonymous
# access is disabled.
#trivy:ignore:AZU-0012
resource "azurerm_storage_account" "tfstate" {
  name                            = var.storage_account_name
  resource_group_name             = azurerm_resource_group.tfstate.name
  location                        = azurerm_resource_group.tfstate.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false

  blob_properties {
    versioning_enabled = true
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "azurerm_storage_container" "tfstate" {
  name               = "tfstate"
  storage_account_id = azurerm_storage_account.tfstate.id
}
