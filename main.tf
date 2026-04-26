terraform {
  backend "azurerm" {}
  required_providers {
    azurerm = {
      source  = "Hashicorp/azurerm"
      version = "4.60.0"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = var.azure_subscription_id
}

resource "azurerm_resource_group" "this" {
  name     = "test-rg-state"
  location = "swedencentral"
}
