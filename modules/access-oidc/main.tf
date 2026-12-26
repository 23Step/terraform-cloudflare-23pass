locals {
  auth_origin             = trimsuffix(trimspace(var.pass23_auth_origin), "/")
  cloudflare_callback_uri = "https://${trimspace(var.team_domain)}.cloudflareaccess.com/cdn-cgi/access/callback"

  policy_include_rules = length(var.include_email_domains) > 0 ? [
    for domain in var.include_email_domains : {
      email_domain = {
        domain = domain
      }
      login_method = null
    }
    ] : [
    {
      email_domain = null
      login_method = {
        id = cloudflare_zero_trust_access_identity_provider.pass23.id
      }
    }
  ]

  policy_require_rules = concat(
    length(var.include_email_domains) > 0 ? [
      {
        login_method = {
          id = cloudflare_zero_trust_access_identity_provider.pass23.id
        }
        oidc = null
      }
    ] : [],
    var.require_au_country ? [
      {
        login_method = null
        oidc = {
          identity_provider_id = cloudflare_zero_trust_access_identity_provider.pass23.id
          claim_name           = "country"
          claim_value          = "AU"
        }
      }
    ] : [],
    var.min_kyc_strength != null ? [
      {
        login_method = null
        oidc = {
          identity_provider_id = cloudflare_zero_trust_access_identity_provider.pass23.id
          claim_name           = "kyc_strength"
          claim_value          = var.min_kyc_strength
        }
      }
    ] : [],
    var.require_hardware_key ? [
      {
        login_method = null
        oidc = {
          identity_provider_id = cloudflare_zero_trust_access_identity_provider.pass23.id
          claim_name           = "hardware_key_verified"
          claim_value          = "true"
        }
      }
    ] : [],
    [
      for claim_name, claim_value in var.extra_oidc_claim_rules : {
        login_method = null
        oidc = {
          identity_provider_id = cloudflare_zero_trust_access_identity_provider.pass23.id
          claim_name           = claim_name
          claim_value          = claim_value
        }
      }
    ]
  )
}

resource "cloudflare_zero_trust_access_identity_provider" "pass23" {
  account_id = var.account_id
  name       = var.idp_name
  type       = "oidc"

  config = {
    client_id     = var.pass23_oidc_client_id
    client_secret = var.pass23_oidc_client_secret
    auth_url      = "${local.auth_origin}/oidc/authorize"
    token_url     = "${local.auth_origin}/oidc/token"
    certs_url     = "${local.auth_origin}/.well-known/oidc-jwks.json"
    pkce_enabled  = var.pkce_enabled
    scopes        = var.scopes
    claims        = var.claims
  }
}

resource "cloudflare_zero_trust_access_policy" "pass23" {
  count = var.create_access_policy ? 1 : 0

  account_id       = var.account_id
  name             = var.access_policy_name
  decision         = var.access_policy_decision
  session_duration = var.access_policy_session_duration
  include          = local.policy_include_rules
  require          = length(local.policy_require_rules) > 0 ? local.policy_require_rules : null
}

resource "cloudflare_zero_trust_access_application" "apps" {
  for_each = var.applications

  account_id                = var.account_id
  name                      = each.value.name
  domain                    = each.value.domain
  type                      = each.value.type
  session_duration          = each.value.session_duration
  allowed_idps              = [cloudflare_zero_trust_access_identity_provider.pass23.id]
  auto_redirect_to_identity = each.value.auto_redirect_to_identity
  app_launcher_visible      = each.value.app_launcher_visible

  policies = var.create_access_policy && each.value.attach_default_policy ? [
    {
      id         = cloudflare_zero_trust_access_policy.pass23[0].id
      precedence = 1
    }
  ] : null
}
