output "access_oidc" {
  description = "Outputs from the access-oidc submodule (null when enable_access_oidc = false)."
  value = var.enable_access_oidc ? {
    identity_provider_id    = module.access_oidc[0].identity_provider_id
    policy_id               = module.access_oidc[0].policy_id
    application_ids         = module.access_oidc[0].application_ids
    cloudflare_callback_uri = module.access_oidc[0].cloudflare_callback_uri
    pass23_setup_summary    = module.access_oidc[0].pass23_setup_summary
  } : null
}

output "site_guard_worker" {
  description = "Outputs from the site-guard-worker submodule (null when enable_site_guard_worker = false)."
  value = var.enable_site_guard_worker ? {
    script_name       = module.site_guard_worker[0].script_name
    script_id         = module.site_guard_worker[0].script_id
    script_etag       = module.site_guard_worker[0].script_etag
    custom_domain_ids = module.site_guard_worker[0].custom_domain_ids
    route_ids         = module.site_guard_worker[0].route_ids
    binding_names     = module.site_guard_worker[0].binding_names
  } : null
}
