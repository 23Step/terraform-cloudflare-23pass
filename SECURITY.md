# Security Policy

## Reporting a Vulnerability

If you discover a security issue in `terraform-cloudflare-23pass`, please report it privately rather than opening a public GitHub issue:

- **Email**: security@23step.com
- **Security Advisory**: Use GitHub's private vulnerability reporting on `23Step/terraform-cloudflare-23pass`

Please include reproduction steps, affected module path/version, and potential impact. We aim to acknowledge reports within 2 business days.

## Security Design Principles

- **PKCE enabled by default**: `modules/access-oidc` enforces `pkce_enabled = true` on `cloudflare_zero_trust_access_identity_provider` and verifies RS256 ID tokens against `https://auth.23pass.com/.well-known/oidc-jwks.json`.
- **Encrypted secret bindings**: `modules/site-guard-worker` binds `PASS23_SECRET_KEY` and optional `ORIGIN_SHARED_SECRET` strictly as Cloudflare `secret_text` bindings rather than plain-text variables, and marks secret inputs `sensitive = true`.
- **Origin bypass protection & fail-closed edge proxying**: The bundled reference Worker template (`modules/site-guard-worker/templates/worker-entry.ts`) strips untrusted client `X-23Pass-*` headers and session cookies before proxying upstream, forwards `X-23Pass-Origin-Secret` when configured, and fails closed (`failOpen: false`) when policy or configuration is unavailable.
- **State hygiene**: Always use encrypted remote state (for example, S3/GCS/Cloudflare R2 with KMS encryption and strict IAM) because Terraform writes input variables—including sensitive client secrets and Worker secret bindings—into state.
