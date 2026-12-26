terraform {
  required_version = ">= 1.6.0"

  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = ">= 5.0.0, < 6.0.0"
    }
  }
}

provider "cloudflare" {}

variable "cloudflare_account_id" {
  type        = string
  description = "Cloudflare Account ID."
}

variable "cloudflare_team_domain" {
  type        = string
  description = "Cloudflare Zero Trust team subdomain (before .cloudflareaccess.com)."
}

variable "pass23_oidc_client_id" {
  type        = string
  description = "23Pass OIDC 3FA Provider client_id (Cloudflare Access preset)."
}

variable "pass23_oidc_client_secret" {
  type        = string
  sensitive   = true
  description = "23Pass OIDC 3FA Provider client_secret."
}

module "access_oidc" {
  source = "../../modules/access-oidc"

  account_id                = var.cloudflare_account_id
  team_domain               = var.cloudflare_team_domain
  pass23_oidc_client_id     = var.pass23_oidc_client_id
  pass23_oidc_client_secret = var.pass23_oidc_client_secret
  create_access_policy      = true
  require_au_country        = true

  applications = {
    internal_dashboard = {
      name   = "Internal Ops Dashboard"
      domain = "ops.example.com.au"
    }
  }
}

output "pass23_setup_summary" {
  description = "Register cloudflare_callback_uri in 23Pass Dashboard -> Login & OIDC."
  value       = module.access_oidc.pass23_setup_summary
}
