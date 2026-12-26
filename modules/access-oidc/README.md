# Cloudflare Zero Trust Access OIDC — 23Pass 3FA / 4FA Login

Provisions **23Pass** as an OpenID Connect (OIDC) Identity Provider in **Cloudflare Zero Trust Access** using the official `cloudflare/cloudflare` (`v5.x`) provider.

## What This Module Creates

1. **Zero Trust Access OIDC Identity Provider** (`cloudflare_zero_trust_access_identity_provider`, `type = "oidc"`) wired to `https://auth.23pass.com` with:
   - Authorization URL: `https://auth.23pass.com/oidc/authorize`
   - Token URL: `https://auth.23pass.com/oidc/token`
   - JWKS URL: `https://auth.23pass.com/.well-known/oidc-jwks.json`
   - PKCE (`S256`) enabled by default (`pkce_enabled = true`)
   - Scopes: `["openid", "profile", "pass23:assurance"]`
   - Imported claims: `["kyc_strength", "kyc_lane", "country", "hardware_key_verified", "verified_factors"]`
2. **Optional Reusable Access Policy** (`cloudflare_zero_trust_access_policy`) enforcing login via 23Pass plus optional OIDC claim rules (`require_au_country`, `min_kyc_strength`, `require_hardware_key`, `extra_oidc_claim_rules`).
3. **Optional Access Applications** (`cloudflare_zero_trust_access_application`) gating internal web apps, admin panels, or Cloudflare Tunnels with 23Pass.

## Usage

```hcl
module "access_oidc" {
  source  = "23Step/23pass/cloudflare//modules/access-oidc"
  version = "~> 1.0"

  account_id                = var.cloudflare_account_id
  team_domain               = "acme-au"
  pass23_oidc_client_id     = var.pass23_oidc_client_id
  pass23_oidc_client_secret = var.pass23_oidc_client_secret

  create_access_policy = true
  require_au_country   = true
  require_hardware_key = true

  applications = {
    internal_admin = {
      name   = "Internal Admin Portal"
      domain = "admin.acme.com.au"
    }
  }
}
```

## 23Pass Dashboard Setup

Register `module.access_oidc.cloudflare_callback_uri` (`https://<team_domain>.cloudflareaccess.com/cdn-cgi/access/callback`) in **23Pass Dashboard -> Login & OIDC -> Cloudflare Access client -> Allowed Redirect URIs**.

> **Note on `min_kyc_strength`:** Cloudflare Access `require` OIDC claim rules evaluate exact string equality. Set your client's **Minimum Assurance Tier** inside the 23Pass Dashboard whenever you want hierarchical enforcement (for example, allowing both `standard` and `strong`), and optionally use `min_kyc_strength = "strong"` in Cloudflare Access for strict Strong-only gating.
