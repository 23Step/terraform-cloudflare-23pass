output "identity_provider_id" {
  description = "Cloudflare Zero Trust Access Identity Provider ID for 23Pass."
  value       = cloudflare_zero_trust_access_identity_provider.pass23.id
}

output "policy_id" {
  description = "Reusable Cloudflare Zero Trust Access Policy ID (null when create_access_policy = false)."
  value       = var.create_access_policy ? cloudflare_zero_trust_access_policy.pass23[0].id : null
}

output "application_ids" {
  description = "Map of application keys to created Cloudflare Zero Trust Access Application IDs."
  value       = { for k, app in cloudflare_zero_trust_access_application.apps : k => app.id }
}

output "cloudflare_callback_uri" {
  description = "Cloudflare Zero Trust OIDC callback URI to register in 23Pass Dashboard -> Login & OIDC -> Allowed Redirect URIs."
  value       = local.cloudflare_callback_uri
}

output "pass23_setup_summary" {
  description = "Summary of Cloudflare Access OIDC configuration and values to verify in the 23Pass Dashboard."
  value = {
    provider_preset         = "cloudflare_access"
    identity_provider_id    = cloudflare_zero_trust_access_identity_provider.pass23.id
    policy_id               = var.create_access_policy ? cloudflare_zero_trust_access_policy.pass23[0].id : null
    application_ids         = { for k, app in cloudflare_zero_trust_access_application.apps : k => app.id }
    cloudflare_callback_uri = local.cloudflare_callback_uri
    auth_origin             = local.auth_origin
    pkce_enabled            = var.pkce_enabled
    scopes                  = var.scopes
    claims                  = var.claims
  }
}
