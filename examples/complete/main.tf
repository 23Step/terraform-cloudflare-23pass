module "pass23_cloudflare" {
  source = "../.."

  account_id = var.cloudflare_account_id

  # 1. Cloudflare Zero Trust Access OIDC (3FA Login for internal apps)
  enable_access_oidc               = true
  access_team_domain               = var.cloudflare_team_domain
  access_pass23_oidc_client_id     = var.pass23_oidc_client_id
  access_pass23_oidc_client_secret = var.pass23_oidc_client_secret
  access_create_policy             = true
  access_require_au_country        = true
  access_require_hardware_key      = true
  access_applications = {
    internal_admin = {
      name   = "Internal Admin Portal"
      domain = "admin.example.com.au"
    }
  }

  # 2. Zero-SDK Edge Site Guard Worker (@23pass/node)
  enable_site_guard_worker    = true
  worker_script_name          = "pass23-site-guard"
  worker_script_path          = "${path.module}/worker.mjs"
  worker_pass23_site_key      = var.pass23_site_key
  worker_pass23_secret_key    = var.pass23_secret_key
  worker_upstream_origin      = var.upstream_origin
  worker_origin_shared_secret = var.origin_shared_secret
  worker_zone_id              = var.cloudflare_zone_id
  worker_custom_domains       = ["app.example.com.au"]
}
