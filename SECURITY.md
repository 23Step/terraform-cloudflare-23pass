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

## Testing & CI Security

- **Fork isolation**: [`.github/workflows/ci.yml`](.github/workflows/ci.yml) executes exclusively on `push` and `pull_request` (never `pull_request_target`) with `permissions: { contents: read }`, `persist-credentials: false`, and zero secrets or cloud tokens.
- **Protected live sandbox environment**: [`.github/workflows/e2e-live.yml`](.github/workflows/e2e-live.yml) runs only via `workflow_dispatch` with strict `choice` inputs, enforces `github.repository_owner == '23Step' && github.ref == 'refs/heads/main'`, separates `npm install --ignore-scripts` bundling into a zero-secret `build-worker` job, isolates Cloudflare credentials inside the `e2e-sandbox` GitHub Environment, refuses to run against production domains (`23pass.com.au`, `23pass.com`, `23vault.com.au`, `23verify.com.au`), passes all inputs via `env:` (no `${{ ... }}` shell interpolation), and tears down ephemeral `e2e-<run_id>` resources in `if: always()` via `terraform destroy` plus a Cloudflare API orphan sweeper. Always bind `e2e-sandbox` strictly to a **dedicated free-tier sandbox Cloudflare Account** (never a production account, since `Workers Scripts: Edit` is account-wide).
- **Immutable Action pinning**: All GitHub Actions are pinned to verified full 40-character commit SHAs.
