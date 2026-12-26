# Changelog

All notable changes to `terraform-cloudflare-23pass` will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-12-26

### Added

- Root module composing `access-oidc` and `site-guard-worker` behind explicit feature toggles (`enable_access_oidc`, `enable_site_guard_worker`).
- `modules/access-oidc`: Provisions a Cloudflare Zero Trust Access OIDC Identity Provider (`cloudflare_zero_trust_access_identity_provider`) wired to 23Pass (`pkce_enabled = true`, `pass23:assurance` scope, `kyc_strength` / `country` / `hardware_key_verified` / `verified_factors` claims), an optional reusable Access policy (`cloudflare_zero_trust_access_policy`) with OIDC claim requirements, and optional protected Access applications (`cloudflare_zero_trust_access_application`).
- `modules/site-guard-worker`: Deploys a customer-bundled `@23pass/node` Edge Site Guard Worker (`cloudflare_workers_script`) on Cloudflare Provider v5 with plain-text and encrypted `secret_text` bindings, optional custom domains (`cloudflare_workers_custom_domain`), optional zone routes (`cloudflare_workers_route`), and a reference TypeScript entrypoint template (`templates/worker-entry.ts`).
- Standalone runnable examples under `examples/complete`, `examples/access-oidc-only`, and `examples/site-guard-worker-only`.
- GitHub Actions CI running `terraform fmt -check`, `terraform validate`, `tflint`, and OpenTofu validation.
