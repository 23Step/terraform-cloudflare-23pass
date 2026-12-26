# Cloudflare Edge Site Guard Worker — Zero-SDK 23Pass Route Guard

Deploys a customer-owned **Cloudflare Worker** running `@23pass/node` (`createCloudflareWorkerHandler`) in front of any HTTP origin (Cloud Run, ECS, EC2, Fly.io, Railway, or legacy monoliths) with **zero 23Pass SDK code in your upstream application**.

## What This Module Creates

1. **Cloudflare Worker Script** (`cloudflare_workers_script`) configured with:
   - ES module bundle (`content_file` + `content_sha256` change tracking)
   - Plain-text bindings: `PASS23_SITE_KEY`, `PASS23_AUTH_ORIGIN`, `UPSTREAM_ORIGIN`, plus optional `plain_text_vars`
   - Encrypted `secret_text` bindings: `PASS23_SECRET_KEY`, optional `ORIGIN_SHARED_SECRET`, plus optional `secret_vars`
2. **Optional Custom Domains** (`cloudflare_workers_custom_domain`) attaching hostnames directly to the Worker
3. **Optional Zone Routes** (`cloudflare_workers_route`) routing URL patterns in an existing Cloudflare zone to the Worker

## Bundling Your Worker Script

Copy [`templates/worker-entry.ts`](templates/worker-entry.ts) into your repo, install `@23pass/node`, and bundle it to a single ES module file (for example, `dist/worker.mjs`) before running Terraform:

```bash
npm install @23pass/node
npx esbuild worker-entry.ts --bundle --format=esm --platform=neutral --conditions=workerd --outfile=dist/worker.mjs
```

## Usage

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
