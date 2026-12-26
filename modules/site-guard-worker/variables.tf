variable "account_id" {
  type        = string
  nullable    = false
  description = "Cloudflare Account ID where the Site Guard Worker is deployed."

  validation {
    condition     = length(trimspace(var.account_id)) > 0
    error_message = "account_id must be a non-empty string."
  }
}

variable "script_name" {
  type        = string
  default     = "pass23-site-guard"
  description = "Name of the Cloudflare Workers script."

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{0,62}$", var.script_name))
    error_message = "script_name must be lowercase alphanumeric with hyphens (1 to 63 characters)."
  }
}

variable "worker_script_path" {
  type        = string
  nullable    = false
  description = "Path to the bundled ES module Worker script (for example, built from templates/worker-entry.ts with @23pass/node)."

  validation {
    condition     = length(trimspace(var.worker_script_path)) > 0
    error_message = "worker_script_path must be a non-empty file path."
  }
}

variable "main_module" {
  type        = string
  default     = null
  description = "Optional ES module entrypoint filename reported to Cloudflare Workers. Defaults to basename(var.worker_script_path)."
}

variable "compatibility_date" {
  type        = string
  default     = "2025-01-01"
  description = "Cloudflare Workers runtime compatibility date (YYYY-MM-DD)."

  validation {
    condition     = can(regex("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", var.compatibility_date))
    error_message = "compatibility_date must be formatted as YYYY-MM-DD."
  }
}

variable "compatibility_flags" {
  type        = set(string)
  default     = ["nodejs_compat"]
  description = "Cloudflare Workers runtime compatibility flags."
}

variable "pass23_site_key" {
  type        = string
  nullable    = false
  description = "23Pass Site Guard public site key (pk_live_... or pk_test_...)."

  validation {
    condition     = length(trimspace(var.pass23_site_key)) > 0
    error_message = "pass23_site_key must be a non-empty string."
  }
}

variable "pass23_secret_key" {
  type        = string
  nullable    = false
  sensitive   = true
  description = "23Pass Site Guard secret key (sk_live_... or sk_test_...), stored as a Cloudflare Workers secret_text binding."

  validation {
    condition     = length(trimspace(var.pass23_secret_key)) > 0
    error_message = "pass23_secret_key must be a non-empty string."
  }
}

variable "pass23_auth_origin" {
  type        = string
  default     = "https://auth.23pass.com"
  description = "Base origin URL of the 23Pass authentication and policy control plane."

  validation {
    condition     = startswith(trimspace(var.pass23_auth_origin), "https://")
    error_message = "pass23_auth_origin must use HTTPS."
  }
}

variable "upstream_origin" {
  type        = string
  nullable    = false
  description = "Protected upstream origin URL (for example, https://origin.acme.com.au) proxied by the Worker after 23Pass verification."

  validation {
    condition     = startswith(trimspace(var.upstream_origin), "https://") || startswith(trimspace(var.upstream_origin), "http://")
    error_message = "upstream_origin must be an http:// or https:// URL."
  }
}

variable "origin_shared_secret" {
  type        = string
  default     = null
  sensitive   = true
  description = "Optional shared secret bound as ORIGIN_SHARED_SECRET and forwarded on X-23Pass-Origin-Secret so the origin can reject direct internet bypasses."
}

variable "plain_text_vars" {
  type        = map(string)
  default     = {}
  description = "Optional additional plain_text environment variable bindings attached to the Worker."
}

variable "secret_vars" {
  type        = map(string)
  default     = {}
  sensitive   = true
  description = "Optional additional secret_text bindings attached to the Worker."
}

variable "zone_id" {
  type        = string
  default     = null
  description = "Cloudflare Zone ID. Required when route_patterns is non-empty and recommended when attaching custom_domains."
}

variable "custom_domains" {
  type        = list(string)
  default     = []
  description = "Optional list of custom hostnames (for example, [\"app.acme.com.au\"]) attached to the Worker via cloudflare_workers_custom_domain."
}

variable "route_patterns" {
  type        = list(string)
  default     = []
  description = "Optional list of Cloudflare zone route patterns (for example, [\"app.acme.com.au/*\"]) attached to the Worker via cloudflare_workers_route."
}
