# ---------------------------------------------------------------------------
# Feature Toggles & Shared Inputs
# ---------------------------------------------------------------------------

variable "enable_access_oidc" {
  type        = bool
  default     = false
  description = "Deploy 23Pass as a Cloudflare Zero Trust Access OIDC Identity Provider (3FA Login / Zero Trust)."
}

variable "enable_site_guard_worker" {
  type        = bool
  default     = false
  description = "Deploy a customer-owned Cloudflare Worker running @23pass/node Site Guard (Zero-SDK Edge Route Guard)."
}

variable "account_id" {
  type        = string
  description = "Cloudflare Account ID where Access and/or Workers resources are provisioned."
}

variable "pass23_auth_origin" {
  type        = string
  default     = "https://auth.23pass.com"
  description = "Base origin URL of the 23Pass authentication and OIDC control plane."
}

# ---------------------------------------------------------------------------
# Cloudflare Access OIDC Inputs (used when enable_access_oidc = true)
# ---------------------------------------------------------------------------

variable "access_team_domain" {
  type        = string
  default     = null
  description = "Cloudflare Zero Trust team subdomain (before .cloudflareaccess.com). Required when enable_access_oidc = true."
}

variable "access_pass23_oidc_client_id" {
  type        = string
  default     = null
  description = "23Pass OIDC 3FA Provider client_id (Cloudflare Access preset). Required when enable_access_oidc = true."
}

variable "access_pass23_oidc_client_secret" {
  type        = string
  default     = null
  sensitive   = true
  description = "23Pass OIDC 3FA Provider client_secret. Required when enable_access_oidc = true."
}

variable "access_idp_name" {
  type        = string
  default     = "23Pass Verified 3FA"
  description = "Display name of the 23Pass OIDC Identity Provider in Cloudflare Zero Trust."
}

variable "access_pkce_enabled" {
  type        = bool
  default     = true
  description = "Enable OAuth 2.0 PKCE (S256) on the Cloudflare Access OIDC identity provider."
}

variable "access_scopes" {
  type        = list(string)
  default     = ["openid", "profile", "pass23:assurance"]
  description = "OIDC scopes requested from 23Pass during Cloudflare Access authentication."
}

variable "access_claims" {
  type        = list(string)
  default     = ["kyc_strength", "kyc_lane", "country", "hardware_key_verified", "verified_factors"]
  description = "23Pass OIDC ID token claims imported by Cloudflare Access."
}

variable "access_create_policy" {
  type        = bool
  default     = true
  description = "Create a reusable Cloudflare Zero Trust Access policy backed by the 23Pass IdP."
}

variable "access_policy_name" {
  type        = string
  default     = "23Pass Verified Access"
  description = "Name of the reusable Cloudflare Zero Trust Access policy."
}

variable "access_policy_decision" {
  type        = string
  default     = "allow"
  description = "Decision for the reusable Cloudflare Access policy (\"allow\", \"deny\", \"non_identity\", or \"bypass\")."
}

variable "access_policy_session_duration" {
  type        = string
  default     = "24h"
  description = "Session duration for the reusable Cloudflare Access policy."
}

variable "access_include_email_domains" {
  type        = list(string)
  default     = []
  description = "Optional list of email domains included in the reusable Access policy."
}

variable "access_require_au_country" {
  type        = bool
  default     = false
  description = "Require the 23Pass OIDC claim country == \"AU\" in the reusable Access policy."
}

variable "access_min_kyc_strength" {
  type        = string
  default     = null
  description = "Optional exact 23Pass OIDC kyc_strength claim requirement (\"lite\", \"standard\", or \"strong\")."
}

variable "access_require_hardware_key" {
  type        = bool
  default     = false
  description = "Require the 23Pass OIDC claim hardware_key_verified == \"true\" in the reusable Access policy."
}

variable "access_extra_oidc_claim_rules" {
  type        = map(string)
  default     = {}
  description = "Optional additional OIDC claim_name => claim_value rules for the reusable Access policy."
}

variable "access_applications" {
  type = map(object({
    name                      = string
    domain                    = string
    type                      = optional(string, "self_hosted")
    session_duration          = optional(string, "24h")
    auto_redirect_to_identity = optional(bool, true)
    app_launcher_visible      = optional(bool, true)
    attach_default_policy     = optional(bool, true)
  }))
  default     = {}
  description = "Optional map of Cloudflare Zero Trust Access applications protected by 23Pass."
}

# ---------------------------------------------------------------------------
# Cloudflare Edge Site Guard Worker Inputs (used when enable_site_guard_worker = true)
# ---------------------------------------------------------------------------

variable "worker_script_name" {
  type        = string
  default     = "pass23-site-guard"
  description = "Name of the Cloudflare Workers script."
}

variable "worker_script_path" {
  type        = string
  default     = null
  description = "Path to the bundled ES module Worker script. Required when enable_site_guard_worker = true."
}

variable "worker_main_module" {
  type        = string
  default     = null
  description = "Optional ES module entrypoint filename reported to Cloudflare Workers."
}

variable "worker_compatibility_date" {
  type        = string
  default     = "2025-01-01"
  description = "Cloudflare Workers compatibility date (YYYY-MM-DD)."
}

variable "worker_compatibility_flags" {
  type        = set(string)
  default     = ["nodejs_compat"]
  description = "Cloudflare Workers compatibility flags."
}

variable "worker_pass23_site_key" {
  type        = string
  default     = null
  description = "23Pass Site Guard public site key (pk_live_...). Required when enable_site_guard_worker = true."
}

variable "worker_pass23_secret_key" {
  type        = string
  default     = null
  sensitive   = true
  description = "23Pass Site Guard secret key (sk_live_...). Required when enable_site_guard_worker = true."
}

variable "worker_upstream_origin" {
  type        = string
  default     = null
  description = "Protected upstream origin URL proxied by the Worker. Required when enable_site_guard_worker = true."
}

variable "worker_origin_shared_secret" {
  type        = string
  default     = null
  sensitive   = true
  description = "Optional shared secret bound as ORIGIN_SHARED_SECRET and sent on X-23Pass-Origin-Secret."
}

variable "worker_plain_text_vars" {
  type        = map(string)
  default     = {}
  description = "Optional additional plain_text bindings attached to the Worker."
}

variable "worker_secret_vars" {
  type        = map(string)
  default     = {}
  sensitive   = true
  description = "Optional additional secret_text bindings attached to the Worker."
}

variable "worker_zone_id" {
  type        = string
  default     = null
  description = "Cloudflare Zone ID used for custom domains and zone routes."
}

variable "worker_custom_domains" {
  type        = list(string)
  default     = []
  description = "Optional list of custom hostnames attached to the Worker."
}

variable "worker_route_patterns" {
  type        = list(string)
  default     = []
  description = "Optional list of Cloudflare zone route patterns routed to the Worker."
}
