# Complete Example — Cloudflare Access OIDC + Edge Site Guard Worker

Deploys both **Cloudflare Zero Trust Access OIDC** (3FA Login) and the **Zero-SDK Edge Site Guard Worker** (`@23pass/node`) using the root module.

> **Before `terraform apply`:** Replace [`worker.mjs`](worker.mjs) with your bundled Worker built from [`modules/site-guard-worker/templates/worker-entry.ts`](../../modules/site-guard-worker/templates/worker-entry.ts).

## Usage

```bash
export CLOUDFLARE_API_TOKEN="<TOKEN>"
terraform init
terraform plan \
  -var="cloudflare_account_id=<ACCOUNT_ID>" \
  -var="cloudflare_zone_id=<ZONE_ID>" \
  -var="cloudflare_team_domain=acme-au" \
  -var="pass23_oidc_client_id=<CLIENT_ID>" \
  -var="pass23_oidc_client_secret=<CLIENT_SECRET>" \
  -var="pass23_site_key=pk_live_..." \
  -var="pass23_secret_key=sk_live_..." \
  -var="upstream_origin=https://origin.example.com.au"
```
