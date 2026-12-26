mock_provider "cloudflare" {}

variables {
  account_id                = "0123456789abcdef0123456789abcdef"
  team_domain               = "acme-au"
  pass23_oidc_client_id     = "pass23_cf_oidc_client"
  pass23_oidc_client_secret = "pass23_cf_oidc_secret"
}

run "access_oidc_full_e2e" {
  command = apply

  module {
    source = "./modules/access-oidc"
  }

  variables {
    include_email_domains = ["acme.com.au"]
    require_au_country    = true
    min_kyc_strength      = "strong"
    require_hardware_key  = true
    extra_oidc_claim_rules = {
      kyc_lane = "strong_id_sms_bank"
    }
    applications = {
      admin = {
        name   = "Internal Admin Portal"
        domain = "admin.acme.com.au"
      }
      staging = {
        name                  = "Staging Portal"
        domain                = "staging.acme.com.au"
        attach_default_policy = false
      }
    }
  }

  assert {
    condition     = cloudflare_zero_trust_access_identity_provider.pass23.type == "oidc"
    error_message = "Cloudflare Access IdP type must be oidc."
  }

  assert {
    condition     = cloudflare_zero_trust_access_identity_provider.pass23.config.pkce_enabled == true
    error_message = "PKCE must be enabled by default on Cloudflare Access OIDC IdP."
  }

  assert {
    condition     = cloudflare_zero_trust_access_identity_provider.pass23.config.auth_url == "https://auth.23pass.com/oidc/authorize"
    error_message = "OIDC authorize URL must target https://auth.23pass.com/oidc/authorize."
  }

  assert {
    condition     = cloudflare_zero_trust_access_identity_provider.pass23.config.token_url == "https://auth.23pass.com/oidc/token"
    error_message = "OIDC token URL must target https://auth.23pass.com/oidc/token."
  }

  assert {
    condition     = cloudflare_zero_trust_access_identity_provider.pass23.config.certs_url == "https://auth.23pass.com/.well-known/oidc-jwks.json"
    error_message = "OIDC JWKS certs URL must target https://auth.23pass.com/.well-known/oidc-jwks.json."
  }

  assert {
    condition     = contains(cloudflare_zero_trust_access_identity_provider.pass23.config.scopes, "pass23:assurance")
    error_message = "OIDC scopes must include pass23:assurance."
  }

  assert {
    condition     = output.cloudflare_callback_uri == "https://acme-au.cloudflareaccess.com/cdn-cgi/access/callback"
    error_message = "cloudflare_callback_uri must format team_domain properly."
  }

  assert {
    condition     = length(cloudflare_zero_trust_access_policy.pass23) == 1 && cloudflare_zero_trust_access_policy.pass23[0].decision == "allow"
    error_message = "Reusable Access allow policy must be created."
  }

  assert {
    condition = anytrue([
      for rule in cloudflare_zero_trust_access_policy.pass23[0].require :
      rule.oidc.claim_name == "country" && rule.oidc.claim_value == "AU"
      if rule.oidc != null
    ])
    error_message = "Policy require rules must enforce OIDC claim country = AU."
  }

  assert {
    condition = anytrue([
      for rule in cloudflare_zero_trust_access_policy.pass23[0].require :
      rule.oidc.claim_name == "kyc_strength" && rule.oidc.claim_value == "strong"
      if rule.oidc != null
    ])
    error_message = "Policy require rules must enforce OIDC claim kyc_strength = strong."
  }

  assert {
    condition = anytrue([
      for rule in cloudflare_zero_trust_access_policy.pass23[0].require :
      rule.oidc.claim_name == "hardware_key_verified" && rule.oidc.claim_value == "true"
      if rule.oidc != null
    ])
    error_message = "Policy require rules must enforce OIDC claim hardware_key_verified = true."
  }

  assert {
    condition = anytrue([
      for rule in cloudflare_zero_trust_access_policy.pass23[0].require :
      rule.oidc.claim_name == "kyc_lane" && rule.oidc.claim_value == "strong_id_sms_bank"
      if rule.oidc != null
    ])
    error_message = "Policy require rules must include extra_oidc_claim_rules."
  }

  assert {
    condition     = contains(cloudflare_zero_trust_access_application.apps["admin"].allowed_idps, cloudflare_zero_trust_access_identity_provider.pass23.id)
    error_message = "Access application must allow the 23Pass OIDC IdP."
  }

  assert {
    condition = anytrue([
      for p in cloudflare_zero_trust_access_application.apps["admin"].policies :
      p.id == cloudflare_zero_trust_access_policy.pass23[0].id
    ])
    error_message = "Access application must attach the reusable 23Pass policy when attach_default_policy = true."
  }

  assert {
    condition     = cloudflare_zero_trust_access_application.apps["staging"].policies == null
    error_message = "Access application must omit policies when attach_default_policy = false."
  }
}

run "access_oidc_without_policy" {
  command = apply

  module {
    source = "./modules/access-oidc"
  }

  variables {
    create_access_policy = false
  }

  assert {
    condition     = output.policy_id == null && length(cloudflare_zero_trust_access_policy.pass23) == 0
    error_message = "Reusable policy must not be created when create_access_policy = false."
  }
}

run "rejects_invalid_team_domain" {
  command = plan

  module {
    source = "./modules/access-oidc"
  }

  variables {
    team_domain = "acme.cloudflareaccess.com"
  }

  expect_failures = [var.team_domain]
}

run "rejects_http_auth_origin" {
  command = plan

  module {
    source = "./modules/access-oidc"
  }

  variables {
    pass23_auth_origin = "http://auth.23pass.com"
  }

  expect_failures = [var.pass23_auth_origin]
}

run "rejects_invalid_kyc_strength" {
  command = plan

  module {
    source = "./modules/access-oidc"
  }

  variables {
    min_kyc_strength = "ultra"
  }

  expect_failures = [var.min_kyc_strength]
}

run "rejects_invalid_policy_decision" {
  command = plan

  module {
    source = "./modules/access-oidc"
  }

  variables {
    access_policy_decision = "permit"
  }

  expect_failures = [var.access_policy_decision]
}

run "rejects_empty_client_secret" {
  command = plan

  module {
    source = "./modules/access-oidc"
  }

  variables {
    pass23_oidc_client_secret = "   "
  }

  expect_failures = [var.pass23_oidc_client_secret]
}
