data "azurerm_key_vault_secret" "sonarcloud_token" {
  name         = "sonarcloud-token"
  key_vault_id = azurerm_key_vault.kv.id

  depends_on = [
    azurerm_role_assignment.deploy_principal_kv_role_assignment
  ]
}

data "azurerm_key_vault_secret" "github_app_pem" {
  name         = "github-app-pem"
  key_vault_id = azurerm_key_vault.kv.id

  depends_on = [
    azurerm_role_assignment.deploy_principal_kv_role_assignment,
    azurerm_key_vault_secret.github_app_pem,
  ]
}

data "azurerm_key_vault_secret" "xi_forums_release_app_pem" {
  name         = azurerm_key_vault_secret.xi_forums_release_app_pem.name
  key_vault_id = azurerm_key_vault.kv.id

  depends_on = [azurerm_role_assignment.deploy_principal_kv_role_assignment]
}
