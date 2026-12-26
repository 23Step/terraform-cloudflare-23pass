mock_provider "cloudflare" {}

variables {
  account_id         = "0123456789abcdef0123456789abcdef"
  script_name        = "acme-site-guard"
  worker_script_path = "examples/complete/worker.mjs"
  pass23_site_key    = "pk_test_cloudflare_worker"
  pass23_secret_key  = "sk_test_cloudflare_worker"
  upstream_origin    = "https://origin.acme.com.au"
}

run "site_guard_worker_bindings_and_routing" {
  command = apply

  module {
    source = "./modules/site-guard-worker"
  }

  variables {
    origin_shared_secret = "origin_shared_secret_e2e"
    plain_text_vars = {
      APP_ENV = "production"
    }
    secret_vars = {
      EXTRA_HMAC_KEY = "hmac_secret_value"
    }
    zone_id        = "fedcba9876543210fedcba9876543210"
    custom_domains = ["app.acme.com.au"]
    route_patterns = ["app.acme.com.au/*"]
  }

  assert {
    condition = anytrue([
      for b in cloudflare_workers_script.site_guard.bindings :
      b.name == "PASS23_SECRET_KEY" && b.type == "secret_text"
    ])
    error_message = "PASS23_SECRET_KEY must be bound strictly as secret_text."
  }

  assert {
    condition = !anytrue([
      for b in cloudflare_workers_script.site_guard.bindings :
      b.name == "PASS23_SECRET_KEY" && b.type == "plain_text"
    ])
    error_message = "PASS23_SECRET_KEY must never be bound as plain_text."
  }

  assert {
    condition = anytrue([
      for b in cloudflare_workers_script.site_guard.bindings :
      b.name == "ORIGIN_SHARED_SECRET" && b.type == "secret_text"
    ])
    error_message = "ORIGIN_SHARED_SECRET must be bound strictly as secret_text."
  }

  assert {
    condition = anytrue([
      for b in cloudflare_workers_script.site_guard.bindings :
      b.name == "EXTRA_HMAC_KEY" && b.type == "secret_text"
    ])
    error_message = "Additional secret_vars must be bound as secret_text."
  }

  assert {
    condition = anytrue([
      for b in cloudflare_workers_script.site_guard.bindings :
      b.name == "PASS23_SITE_KEY" && b.type == "plain_text" && b.text == "pk_test_cloudflare_worker"
    ])
    error_message = "PASS23_SITE_KEY must be bound as plain_text."
  }

  assert {
    condition = anytrue([
      for b in cloudflare_workers_script.site_guard.bindings :
      b.name == "UPSTREAM_ORIGIN" && b.type == "plain_text" && b.text == "https://origin.acme.com.au"
    ])
    error_message = "UPSTREAM_ORIGIN must be bound as plain_text."
  }

  assert {
    condition = anytrue([
      for b in cloudflare_workers_script.site_guard.bindings :
      b.name == "PASS23_AUTH_ORIGIN" && b.type == "plain_text" && b.text == "https://auth.23pass.com"
    ])
    error_message = "PASS23_AUTH_ORIGIN must default to https://auth.23pass.com."
  }

  assert {
    condition     = cloudflare_workers_custom_domain.domains["app.acme.com.au"].service == "acme-site-guard"
    error_message = "Custom domain must bind to the Worker script name."
  }

  assert {
    condition     = cloudflare_workers_custom_domain.domains["app.acme.com.au"].zone_id == "fedcba9876543210fedcba9876543210"
    error_message = "Custom domain must attach to the configured zone_id."
  }

  assert {
    condition     = cloudflare_workers_route.routes["app.acme.com.au/*"].script == "acme-site-guard"
    error_message = "Zone route must dispatch to the Worker script name."
  }

  assert {
    condition     = cloudflare_workers_script.site_guard.main_module == "worker.mjs"
    error_message = "main_module must default to basename(worker_script_path)."
  }

  assert {
    condition     = contains(output.binding_names.secret_text, "PASS23_SECRET_KEY") && contains(output.binding_names.secret_text, "ORIGIN_SHARED_SECRET")
    error_message = "binding_names.secret_text must report all secret bindings."
  }
}

run "site_guard_worker_without_origin_secret" {
  command = apply

  module {
    source = "./modules/site-guard-worker"
  }

  assert {
    condition     = !contains(output.binding_names.secret_text, "ORIGIN_SHARED_SECRET")
    error_message = "ORIGIN_SHARED_SECRET must be omitted when origin_shared_secret is null."
  }
}

run "rejects_invalid_script_name" {
  command = plan

  module {
    source = "./modules/site-guard-worker"
  }

  variables {
    script_name = "Invalid_Worker_Name"
  }

  expect_failures = [var.script_name]
}

run "rejects_http_auth_origin" {
  command = plan

  module {
    source = "./modules/site-guard-worker"
  }

  variables {
    pass23_auth_origin = "http://auth.23pass.com"
  }

  expect_failures = [var.pass23_auth_origin]
}

run "rejects_invalid_upstream_origin" {
  command = plan

  module {
    source = "./modules/site-guard-worker"
  }

  variables {
    upstream_origin = "ftp://origin.acme.com.au"
  }

  expect_failures = [var.upstream_origin]
}

run "rejects_empty_secret_key" {
  command = plan

  module {
    source = "./modules/site-guard-worker"
  }

  variables {
    pass23_secret_key = "   "
  }

  expect_failures = [var.pass23_secret_key]
}

run "rejects_route_patterns_without_zone_id" {
  command = plan

  module {
    source = "./modules/site-guard-worker"
  }

  variables {
    zone_id        = null
    route_patterns = ["app.acme.com.au/*"]
  }

  expect_failures = [cloudflare_workers_route.routes]
}
