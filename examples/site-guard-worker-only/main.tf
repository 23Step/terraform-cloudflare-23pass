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

variable "cloudflare_zone_id" {
  type        = string
  description = "Cloudflare Zone ID."
}

variable "pass23_site_key" {
  type        = string
  description = "23Pass Site Guard public site key (pk_live_...)."
}

variable "pass23_secret_key" {
  type        = string
  sensitive   = true
  description = "23Pass Site Guard secret key (sk_live_...)."
}

variable "upstream_origin" {
  type        = string
  description = "Protected upstream origin URL."
}

variable "origin_shared_secret" {
  type        = string
  default     = null
  sensitive   = true
  description = "Optional shared secret forwarded via X-23Pass-Origin-Secret."
}

module "site_guard_worker" {
  source = "../../modules/site-guard-worker"

  account_id           = var.cloudflare_account_id
  zone_id              = var.cloudflare_zone_id
  script_name          = "pass23-site-guard"
  worker_script_path   = "${path.module}/worker.mjs"
  pass23_site_key      = var.pass23_site_key
  pass23_secret_key    = var.pass23_secret_key
  upstream_origin      = var.upstream_origin
  origin_shared_secret = var.origin_shared_secret
  custom_domains       = ["app.example.com.au"]
}

output "script_name" {
  description = "Deployed Cloudflare Worker script name."
  value       = module.site_guard_worker.script_name
}

output "binding_names" {
  description = "Configured plain_text and secret_text bindings."
  value       = module.site_guard_worker.binding_names
}
