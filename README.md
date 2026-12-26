# Terraform & OpenTofu Module: Cloudflare for 23Pass, 23Verify & 23Vault

[![CI](https://github.com/23Step/terraform-cloudflare-23pass/actions/workflows/ci.yml/badge.svg)](https://github.com/23Step/terraform-cloudflare-23pass/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Official **Terraform** and **OpenTofu** module for integrating **Cloudflare** (`cloudflare/cloudflare` `v5.x`) with the **23Step** identity & trust suite — **23Pass**, **23Verify**, and **23Vault**.

## Site Guard vs. 3FA Login (Clear Separation)

This repository cleanly separates 23Pass's two Cloudflare deployment patterns into independent, composable submodules:

- **3FA Login / Zero Trust (`modules/access-oidc`)**: Wires **Cloudflare Zero Trust Access** to `https://auth.23pass.com` as an OIDC Identity Provider (`pkce_enabled = true`, `pass23:assurance` scope, `kyc_strength` / `country` / `hardware_key_verified` claims) to gate internal web apps, admin panels, and Cloudflare Tunnels.
- **Zero-SDK Edge Site Guard (`modules/site-guard-worker`)**: Deploys a customer-owned **Cloudflare Worker** running `@23pass/node` (`createCloudflareWorkerHandler`) with native `request.cf` geo/ASN inspection, encrypted `secret_text` bindings, and `X-23Pass-Origin-Secret` origin protection—requiring zero 23Pass SDK code in your upstream app.

## Submodules

| Module | Registry Source | What It Provisions |
| --- | --- | --- |
| **Root (all-in-one)** | `23Step/23pass/cloudflare` | Composes `access-oidc` and `site-guard-worker` behind explicit feature toggles (`enable_access_oidc`, `enable_site_guard_worker`) |
| **Access OIDC (3FA / Zero Trust)** | `23Step/23pass/cloudflare//modules/access-oidc` | `cloudflare_zero_trust_access_identity_provider` (`type = "oidc"`, PKCE enabled), optional reusable `cloudflare_zero_trust_access_policy` with OIDC claim rules, and optional `cloudflare_zero_trust_access_application` map |
| **Edge Site Guard Worker** | `23Step/23pass/cloudflare//modules/site-guard-worker` | `cloudflare_workers_script` (`@23pass/node` bundle), plain-text & `secret_text` bindings, optional `cloudflare_workers_custom_domain`, optional `cloudflare_workers_route`, plus reference [`worker-entry.ts`](modules/site-guard-worker/templates/worker-entry.ts) |

## Quick Start

### 1. Cloudflare Zero Trust Access OIDC (23Pass 3FA Login)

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

After applying, register `module.access_oidc.cloudflare_callback_uri` (`https://<team_domain>.cloudflareaccess.com/cdn-cgi/access/callback`) in **23Pass Dashboard -> Login & OIDC -> Cloudflare Access client -> Allowed Redirect URIs**.

### 2. Zero-SDK Edge Site Guard Worker (`@23pass/node`)

Bundle [`modules/site-guard-worker/templates/worker-entry.ts`](modules/site-guard-worker/templates/worker-entry.ts) with `@23pass/node`, then deploy:

```hcl
module "site_guard_worker" {
  source  = "23Step/23pass/cloudflare//modules/site-guard-worker"
  version = "~> 1.0"

  account_id           = var.cloudflare_account_id
  zone_id              = var.cloudflare_zone_id
  script_name          = "acme-site-guard"
  worker_script_path   = "${path.module}/dist/worker.mjs"
  pass23_site_key      = var.pass23_site_key
  pass23_secret_key    = var.pass23_secret_key
  upstream_origin      = "https://origin.acme.com.au"
  origin_shared_secret = var.origin_shared_secret
  custom_domains       = ["app.acme.com.au"]
}
```

## Security Highlights

- **PKCE (`S256`) enforced by default** on Cloudflare Access OIDC (`pkce_enabled = true`) with RS256 JWKS verification against `https://auth.23pass.com/.well-known/oidc-jwks.json`.
- **Encrypted `secret_text` Worker bindings** for `PASS23_SECRET_KEY` and `ORIGIN_SHARED_SECRET`—never stored in plain-text env vars.
- **Anti-spoofing & fail-closed edge proxy**: Reference `worker-entry.ts` strips untrusted client `X-23Pass-*` headers and session cookies before forwarding upstream and sets `failOpen: false`.
- **Opt-in root composition**: Both `enable_access_oidc` and `enable_site_guard_worker` default to `false` so nothing is provisioned unexpectedly.

## Requirements

| Name | Version |
| --- | --- |
| `terraform` / `tofu` | `>= 1.6.0` |
| `cloudflare/cloudflare` | `>= 5.0.0, < 6.0.0` |

## Examples

- [`examples/complete`](examples/complete) — Both Cloudflare Zero Trust Access OIDC and the Edge Site Guard Worker in one configuration
- [`examples/access-oidc-only`](examples/access-oidc-only) — Minimal Cloudflare Zero Trust Access OIDC + protected app
- [`examples/site-guard-worker-only`](examples/site-guard-worker-only) — Minimal Edge Site Guard Worker + custom domain & zone route

## Testing & CI Security

- **Fork-safe zero-secret CI ([`.github/workflows/ci.yml`](.github/workflows/ci.yml))**: Runs on `push` and `pull_request` (never `pull_request_target`) with `permissions: { contents: read }`, `persist-credentials: false`, and zero cloud credentials. Executes `terraform fmt`/`validate`/`test`, `tofu validate`/`test` (inline `mock_provider` tests in [`tests/`](tests/)), `tflint`, and a real zero-secret Worker runtime E2E (`e2e-worker-runtime`) that bundles [`worker-entry.ts`](modules/site-guard-worker/templates/worker-entry.ts) with `@23pass/node` and verifies live `fetch()` routing, header/cookie anti-spoofing, `/admin/*` gating, and `/__23pass/callback` handling.
- **Maintainer-only live sandbox E2E ([`.github/workflows/e2e-live.yml`](.github/workflows/e2e-live.yml))**: `workflow_dispatch`-only with strict `choice` inputs, guarded by `github.repository_owner == '23Step' && github.ref == 'refs/heads/main'` and isolated to the protected `e2e-sandbox` GitHub Environment. Bundles `worker-entry.ts` in a separate zero-secret `build-worker` job (`--ignore-scripts`, pinned versions), refuses production domains (`23pass.*`, `23vault.*`, `23verify.*`), applies ephemeral `e2e-<run_id>` resources against a **dedicated free-tier sandbox Cloudflare account** (optionally exercising live HTTPS edge TLS, `/__edge-health`, `/admin/*` `302`/`401` enforcement, Custom Domains, and Zone Routes on a throwaway zone via `vars.CLOUDFLARE_ZONE_ID` + `vars.CLOUDFLARE_SANDBOX_DOMAIN`), asserts zero drift (`terraform plan -detailed-exitcode`), and guarantees teardown via `if: always()` `terraform destroy` + a Cloudflare API orphan sweeper.
- **Supply-chain hardening**: Every GitHub Action across all workflows is pinned to an immutable full 40-character commit SHA.

## Official 23Step Terraform & OpenTofu Modules

| Repository | Registry Source | Site Guard (Route Guard) | 3FA Login & Enterprise SSO |
| --- | --- | --- | --- |
| [`23Step/terraform-azuread-23pass`](https://github.com/23Step/terraform-azuread-23pass) | `23Step/23pass/azuread` | — *(see `azurerm`)* | Entra ID EAM 3FA/4FA, secretless WIF/SAML SSO, 9 App Roles, My Apps tiles, Conditional Access |
| [`23Step/terraform-cloudflare-23pass`](https://github.com/23Step/terraform-cloudflare-23pass) | `23Step/23pass/cloudflare` | Customer-owned Edge Worker (`@23pass/node`) + custom domains / routes | Cloudflare Zero Trust Access OIDC IdP (`pkce_enabled = true`) + policies & apps |
| [`23Step/terraform-aws-23pass`](https://github.com/23Step/terraform-aws-23pass) | `23Step/23pass/aws` | ECS Fargate `23pass-authd` proxy sidecar + Secrets Manager | AWS Cognito User Pool OIDC IdP + app client |
| [`23Step/terraform-google-23pass`](https://github.com/23Step/terraform-google-23pass) | `23Step/23pass/google` | Sydney Cloud Run v2 `23pass-authd` sidecar/service + Secret Manager | GCP Identity Platform / Firebase Auth OIDC IdP |
| [`23Step/terraform-azurerm-23pass`](https://github.com/23Step/terraform-azurerm-23pass) | `23Step/23pass/azurerm` | Azure Container Apps `23pass-authd` sidecar + Key Vault | — *(see `azuread`)* |
| [`23Step/terraform-kubernetes-23pass`](https://github.com/23Step/terraform-kubernetes-23pass) | `23Step/23pass/kubernetes` | Hardened `23pass-authd` Deployment, Service, PDB, NetworkPolicy + NGINX/Traefik/Envoy-Istio wiring | — |
| [`23Step/terraform-okta-23pass`](https://github.com/23Step/terraform-okta-23pass) | `23Step/23pass/okta` | — | Okta OIDC/SAML Dashboard SSO, 9 RBAC groups, bookmark tiles + upstream OIDC 3FA IdP & discovery routing |
| [`23Step/terraform-auth0-23pass`](https://github.com/23Step/terraform-auth0-23pass) | `23Step/23pass/auth0` | — | Auth0 Enterprise OIDC connection + Node 22 Post-Login Action enforcing `kyc_strength`, country & FIDO2 hardware keys |
| [`23Step/terraform-keycloak-23pass`](https://github.com/23Step/terraform-keycloak-23pass) | `23Step/23pass/keycloak` | — | Keycloak (`keycloak/keycloak`) OIDC/SAML Dashboard SSO, 9 RBAC groups + upstream OIDC broker with claim mappers |
| [`23Step/terraform-pingone-23pass`](https://github.com/23Step/terraform-pingone-23pass) | `23Step/23pass/pingone` | — | PingOne OIDC/SAML Dashboard SSO, 9 RBAC groups + upstream external OIDC 3FA IdP |

## Security & License

- See [SECURITY.md](SECURITY.md) for responsible disclosure.
- Licensed under the [MIT License](LICENSE).
