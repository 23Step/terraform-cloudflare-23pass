variable "account_id" {
  type        = string
  nullable    = false
  description = "Cloudflare Account ID where the Zero Trust Access identity provider, policy, and applications are created."

  validation {
    condition     = length(trimspace(var.account_id)) > 0
    error_message = "account_id must be a non-empty string."
  }
}

variable "team_domain" {
  type        = string
  nullable    = false
  description = "Cloudflare Zero Trust team name (the subdomain before .cloudflareaccess.com), used to compute the OIDC callback URI."

  validation {
    condition     = can(regex("^[a-zA-Z0-9-]+$", var.team_domain))
    error_message = "team_domain must contain only letters, numbers, and hyphens (do not include .cloudflareaccess.com)."
  }
}

variable "pass23_oidc_client_id" {
  type        = string
  nullable    = false
  description = "23Pass OIDC 3FA Provider client_id (created in 23Pass Dashboard -> Login & OIDC -> Cloudflare Access preset)."

  validation {
    condition     = length(trimspace(var.pass23_oidc_client_id)) > 0
    error_message = "pass23_oidc_client_id must be a non-empty string."
  }
}

variable "pass23_oidc_client_secret" {
  type        = string
  nullable    = false
  sensitive   = true
  description = "23Pass OIDC 3FA Provider client_secret."

  validation {
    condition     = length(trimspace(var.pass23_oidc_client_secret)) > 0
    error_message = "pass23_oidc_client_secret must be a non-empty string."
  }
}

variable "pass23_auth_origin" {
  type        = string
  default     = "https://auth.23pass.com"
  description = "Base origin URL of the 23Pass OIDC Identity Provider."

  validation {
    condition     = startswith(trimspace(var.pass23_auth_origin), "https://")
    error_message = "pass23_auth_origin must use HTTPS."
  }
}

variable "idp_name" {
  type        = string
  default     = "23Pass Verified 3FA"
  description = "Display name of the 23Pass OIDC Identity Provider shown in Cloudflare Zero Trust Access."
}

variable "pkce_enabled" {
  type        = bool
  default     = true
  description = "Enable OAuth 2.0 PKCE (S256) on the Cloudflare Access OIDC identity provider (strongly recommended)."
}

variable "scopes" {
  type        = list(string)
  default     = ["openid", "profile", "pass23:assurance"]
  description = "OIDC scopes requested from 23Pass during Cloudflare Access authentication."
}

variable "claims" {
  type        = list(string)
  default     = ["kyc_strength", "kyc_lane", "country", "hardware_key_verified", "verified_factors"]
  description = "Custom 23Pass OIDC ID token claims imported by Cloudflare Access for Zero Trust policy evaluation."
}

variable "create_access_policy" {
  type        = bool
  default     = true
  description = "Create a reusable Cloudflare Zero Trust Access policy backed by the 23Pass OIDC Identity Provider."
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

  validation {
    condition     = contains(["allow", "deny", "non_identity", "bypass"], var.access_policy_decision)
    error_message = "access_policy_decision must be one of \"allow\", \"deny\", \"non_identity\", or \"bypass\"."
  }
}

variable "access_policy_session_duration" {
  type        = string
  default     = "24h"
  description = "Session duration for the reusable Cloudflare Access policy (for example, \"12h\" or \"24h\")."
}

variable "include_email_domains" {
  type        = list(string)
  default     = []
  description = "Optional list of allowed email domains in the reusable Access policy. When empty, all users authenticated by the 23Pass IdP are included."
}

variable "require_au_country" {
  type        = bool
  default     = false
  description = "Require the 23Pass OIDC claim country == \"AU\" in the reusable Access policy."
}

variable "min_kyc_strength" {
  type        = string
  default     = null
  description = "Optional exact 23Pass OIDC kyc_strength claim requirement (\"lite\", \"standard\", or \"strong\"). Because Cloudflare Access OIDC claim rules match exact strings, also configure your client's Minimum Assurance Tier in 23Pass Dashboard for hierarchical enforcement (for example, Standard or higher)."

  validation {
    condition     = var.min_kyc_strength == null ? true : contains(["lite", "standard", "strong"], var.min_kyc_strength)
    error_message = "min_kyc_strength must be null or one of \"lite\", \"standard\", or \"strong\"."
  }
}

variable "require_hardware_key" {
  type        = bool
  default     = false
  description = "Require the 23Pass OIDC claim hardware_key_verified == \"true\" (FIDO2 hardware security key) in the reusable Access policy."
}

variable "extra_oidc_claim_rules" {
  type        = map(string)
  default     = {}
  description = "Optional additional OIDC claim_name => claim_value requirements added to the reusable Access policy."
}

variable "applications" {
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
  description = "Optional map of Cloudflare Zero Trust Access applications protected by the 23Pass OIDC Identity Provider."
}
