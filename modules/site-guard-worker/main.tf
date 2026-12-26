locals {
  auth_origin              = trimsuffix(trimspace(var.pass23_auth_origin), "/")
  main_module              = coalesce(var.main_module, basename(var.worker_script_path))
  has_origin_shared_secret = nonsensitive(var.origin_shared_secret != null ? length(trimspace(var.origin_shared_secret)) > 0 : false)

  base_plain_text_vars = merge(
    {
      PASS23_SITE_KEY    = var.pass23_site_key
      PASS23_AUTH_ORIGIN = local.auth_origin
      UPSTREAM_ORIGIN    = var.upstream_origin
    },
    var.plain_text_vars,
  )

  plain_text_bindings = [
    for k in sort(keys(local.base_plain_text_vars)) : {
      name = k
      type = "plain_text"
      text = local.base_plain_text_vars[k]
    }
  ]

  base_secret_vars = merge(
    {
      PASS23_SECRET_KEY = var.pass23_secret_key
    },
    local.has_origin_shared_secret ? {
      ORIGIN_SHARED_SECRET = var.origin_shared_secret
    } : {},
    var.secret_vars,
  )

  secret_text_bindings = [
    for k in sort(keys(local.base_secret_vars)) : {
      name = k
      type = "secret_text"
      text = local.base_secret_vars[k]
    }
  ]

  plain_text_binding_names = sort(keys(local.base_plain_text_vars))
  secret_binding_names = sort(concat(
    ["PASS23_SECRET_KEY"],
    local.has_origin_shared_secret ? ["ORIGIN_SHARED_SECRET"] : [],
    nonsensitive(keys(var.secret_vars)),
  ))
}

resource "cloudflare_workers_script" "site_guard" {
  account_id          = var.account_id
  script_name         = var.script_name
  main_module         = local.main_module
  content_file        = var.worker_script_path
  content_sha256      = filesha256(var.worker_script_path)
  compatibility_date  = var.compatibility_date
  compatibility_flags = length(var.compatibility_flags) > 0 ? var.compatibility_flags : null
  bindings            = concat(local.plain_text_bindings, local.secret_text_bindings)
}

resource "cloudflare_workers_custom_domain" "domains" {
  for_each = toset(var.custom_domains)

  account_id = var.account_id
  hostname   = each.value
  service    = cloudflare_workers_script.site_guard.script_name
  zone_id    = var.zone_id
}

resource "cloudflare_workers_route" "routes" {
  for_each = toset(var.route_patterns)

  zone_id = var.zone_id
  pattern = each.value
  script  = cloudflare_workers_script.site_guard.script_name

  lifecycle {
    precondition {
      condition     = var.zone_id != null ? length(trimspace(var.zone_id)) > 0 : false
      error_message = "zone_id must be set when route_patterns is non-empty."
    }
  }
}
