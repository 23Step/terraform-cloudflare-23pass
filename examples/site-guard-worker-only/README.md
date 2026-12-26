# Cloudflare Site Guard Worker Only Example

Minimal configuration deploying the customer-owned **`@23pass/node` Edge Site Guard Worker** with a custom domain.

> **Before `terraform apply`:** Replace [`worker.mjs`](worker.mjs) with your bundled Worker built from [`modules/site-guard-worker/templates/worker-entry.ts`](../../modules/site-guard-worker/templates/worker-entry.ts).

```bash
export CLOUDFLARE_API_TOKEN="<TOKEN>"
terraform init
terraform apply \
  -var="cloudflare_account_id=<ACCOUNT_ID>" \
  -var="cloudflare_zone_id=<ZONE_ID>" \
  -var="pass23_site_key=pk_live_..." \
  -var="pass23_secret_key=sk_live_..." \
  -var="upstream_origin=https://origin.example.com.au"
```
