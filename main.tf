module "access_oidc" {
  source = "./modules/access-oidc"
  count  = var.enable_access_oidc ? 1 : 0

  account_id                     = var.account_id
  team_domain                    = var.access_team_domain
  pass23_oidc_client_id          = var.access_pass23_oidc_client_id
  pass23_oidc_client_secret      = var.access_pass23_oidc_client_secret
  pass23_auth_origin             = var.pass23_auth_origin
  idp_name                       = var.access_idp_name
  pkce_enabled                   = var.access_pkce_enabled
  scopes                         = var.access_scopes
  claims                         = var.access_claims
  create_access_policy           = var.access_create_policy
  access_policy_name             = var.access_policy_name
  access_policy_decision         = var.access_policy_decision
  access_policy_session_duration = var.access_policy_session_duration
  include_email_domains          = var.access_include_email_domains
  require_au_country             = var.access_require_au_country
  min_kyc_strength               = var.access_min_kyc_strength
  require_hardware_key           = var.access_require_hardware_key
  extra_oidc_claim_rules         = var.access_extra_oidc_claim_rules
  applications                   = var.access_applications
}

module "site_guard_worker" {
  source = "./modules/site-guard-worker"
  count  = var.enable_site_guard_worker ? 1 : 0

  account_id           = var.account_id
  script_name          = var.worker_script_name
  worker_script_path   = var.worker_script_path
  main_module          = var.worker_main_module
  compatibility_date   = var.worker_compatibility_date
  compatibility_flags  = var.worker_compatibility_flags
  pass23_site_key      = var.worker_pass23_site_key
  pass23_secret_key    = var.worker_pass23_secret_key
  pass23_auth_origin   = var.pass23_auth_origin
  upstream_origin      = var.worker_upstream_origin
  origin_shared_secret = var.worker_origin_shared_secret
  plain_text_vars      = var.worker_plain_text_vars
  secret_vars          = var.worker_secret_vars
  zone_id              = var.worker_zone_id
  custom_domains       = var.worker_custom_domains
  route_patterns       = var.worker_route_patterns
}
