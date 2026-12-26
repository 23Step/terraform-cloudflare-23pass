mock_provider "cloudflare" {}

run "root_disabled_defaults" {
  command = apply

  variables {
    account_id = "0123456789abcdef0123456789abcdef"
  }

  assert {
    condition     = output.access_oidc == null
    error_message = "access_oidc output must be null when enable_access_oidc = false."
  }

  assert {
    condition     = output.site_guard_worker == null
    error_message = "site_guard_worker output must be null when enable_site_guard_worker = false."
  }
}

run "root_both_modules_enabled" {
  command = apply

  variables {
    account_id = "0123456789abcdef0123456789abcdef"

    enable_access_oidc               = true
    access_team_domain               = "acme-au"
    access_pass23_oidc_client_id     = "pass23_cf_client_test"
    access_pass23_oidc_client_secret = "pass23_cf_secret_test"
    access_require_au_country        = true
    access_min_kyc_strength          = "strong"
    access_require_hardware_key      = true
    access_applications = {
      admin = {
        name   = "Admin Portal"
        domain = "admin.acme.com.au"
      }
    }

    enable_site_guard_worker    = true
    worker_script_name          = "acme-site-guard"
    worker_script_path          = "examples/complete/worker.mjs"
    worker_pass23_site_key      = "pk_test_cloudflare_root"
    worker_pass23_secret_key    = "sk_test_cloudflare_root"
    worker_upstream_origin      = "https://origin.acme.com.au"
    worker_origin_shared_secret = "shared_origin_secret_test"
    worker_zone_id              = "fedcba9876543210fedcba9876543210"
    worker_custom_domains       = ["app.acme.com.au"]
    worker_route_patterns       = ["app.acme.com.au/*"]
  }

  assert {
    condition     = output.access_oidc != null
    error_message = "access_oidc output must be populated when enable_access_oidc = true."
  }

  assert {
    condition     = output.access_oidc.cloudflare_callback_uri == "https://acme-au.cloudflareaccess.com/cdn-cgi/access/callback"
    error_message = "Root access_oidc callback URI must match team_domain."
  }

  assert {
    condition     = output.access_oidc.pass23_setup_summary.pkce_enabled == true
    error_message = "PKCE must remain enabled in pass23_setup_summary."
  }

  assert {
    condition     = contains(keys(output.access_oidc.application_ids), "admin")
    error_message = "Configured Access application must be present in application_ids."
  }

  assert {
    condition     = output.site_guard_worker != null
    error_message = "site_guard_worker output must be populated when enable_site_guard_worker = true."
  }

  assert {
    condition     = output.site_guard_worker.script_name == "acme-site-guard"
    error_message = "Worker script_name output must match configured worker_script_name."
  }

  assert {
    condition     = contains(output.site_guard_worker.binding_names.secret_text, "PASS23_SECRET_KEY") && contains(output.site_guard_worker.binding_names.secret_text, "ORIGIN_SHARED_SECRET")
    error_message = "PASS23_SECRET_KEY and ORIGIN_SHARED_SECRET must be registered as secret_text bindings."
  }

  assert {
    condition     = !contains(output.site_guard_worker.binding_names.plain_text, "PASS23_SECRET_KEY") && !contains(output.site_guard_worker.binding_names.plain_text, "ORIGIN_SHARED_SECRET")
    error_message = "Secrets must never appear in plain_text bindings."
  }
}
