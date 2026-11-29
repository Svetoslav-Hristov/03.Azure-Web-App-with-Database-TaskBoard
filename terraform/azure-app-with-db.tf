#Provider

provider "azurerm" {
  features {}
}

#Random Integer Generator

resource "random_integer" "ri" {
  min = 10000
  max = 99999

}

# Resource Group

resource "azurerm_resource_group" "TaskBoardRG" {
  name     = "task-board-rg-${random_integer.ri.result}"
  location = "Sweden Central"
}

# Service Plan  

resource "azurerm_service_plan" "TaskBoardServicePlan" {
  name                = "task-board-service-plan-${random_integer.ri.result}"
  resource_group_name = azurerm_resource_group.TaskBoardRG.name
  location            = azurerm_resource_group.TaskBoardRG.location
  os_type             = "Linux"
  sku_name            = "F1"
}

#Web App

resource "azurerm_linux_web_app" "TaskBoardApp" {
  name                = "task-board-app-${random_integer.ri.result}"
  resource_group_name = azurerm_resource_group.TaskBoardRG.name
  location            = azurerm_service_plan.TaskBoardServicePlan.location
  service_plan_id     = azurerm_service_plan.TaskBoardServicePlan.id

  site_config {
    application_stack {
      dotnet_version = "6.0"
    }
    always_on = false
  }

  connection_string {
    name  = "DefaultConnection"
    type  = "SQLAzure"
    value = "Data Source=${azurerm_mssql_server.TaskBoardSQLServer.name}.database.windows.net,1433;Initial Catalog=${azurerm_mssql_database.TaskBoardSQLDatabase.name};User ID=${azurerm_mssql_server.TaskBoardSQLServer.administrator_login};Password=${azurerm_mssql_server.TaskBoardSQLServer.administrator_login_password};Trusted_Connection=False;MultipleActiveResultSets=True;"
  }
}

#SQL Server

resource "azurerm_mssql_server" "TaskBoardSQLServer" {
  name                         = "task-board-sql-server-${random_integer.ri.result}"
  resource_group_name          = azurerm_resource_group.TaskBoardRG.name
  location                     = azurerm_resource_group.TaskBoardRG.location
  version                      = "12.0"
  administrator_login          = "REPLACE_WITH_YOUR_LOGIN"
  administrator_login_password = "REPLACE_WITH_YOUR_PASSWORD"
}

resource "azurerm_mssql_firewall_rule" "TaskBoardFirewallRule" {
  name             = "FirewallRule1"
  server_id        = azurerm_mssql_server.TaskBoardSQLServer.id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "0.0.0.0"
}

#SQL Database

resource "azurerm_mssql_database" "TaskBoardSQLDatabase" {
  name                 = "task-board-sql-database-${random_integer.ri.result}"
  server_id            = azurerm_mssql_server.TaskBoardSQLServer.id
  collation            = "SQL_Latin1_General_CP1_CI_AS"
  license_type         = "LicenseIncluded"
  max_size_gb          = 2
  sku_name             = "S0"
  zone_redundant       = false
  storage_account_type = "Local"

  # prevent the possibility of accidental data loss
 
}


# Repository

resource "azurerm_app_service_source_control" "TaskBoardSC" {
  app_id   = azurerm_linux_web_app.TaskBoardApp.id
  repo_url = "https://github.com/Svetoslav-Hristov/03.Azure-Web-App-with-Database-TaskBoard"
  branch   = "main"
}

