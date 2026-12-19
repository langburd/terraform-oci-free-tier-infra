resource "oci_vault_secret" "argocd_notifications_slack_token" {
  compartment_id = module.dev_compartment.compartment_id
  key_id         = module.vault.key_id
  secret_name    = "argocd-notifications-slack-token"
  vault_id       = module.vault.vault_id
  description    = "Slack bot token for ArgoCD notifications, synced by External Secrets Operator."
  freeform_tags  = local.default_tags

  secret_content {
    content_type = "BASE64"
    content      = base64encode(var.argocd_notifications_slack_token)
  }
}
