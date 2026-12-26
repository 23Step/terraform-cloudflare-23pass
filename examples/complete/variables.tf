variable "cloudflare_account_id" {
  type        = string
  description = "Cloudflare Account ID."
}

variable "cloudflare_zone_id" {
  type        = string
  description = "Cloudflare Zone ID for custom domain and route attachment."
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
  description = "Protected upstream origin URL proxied by the Site Guard Worker."
}

variable "origin_shared_secret" {
  type        = string
  default     = null
  sensitive   = true
  description = "Optional shared secret sent via X-23Pass-Origin-Secret."
}
