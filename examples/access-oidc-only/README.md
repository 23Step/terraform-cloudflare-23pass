# Cloudflare Access OIDC Only Example

Minimal configuration deploying **23Pass** as a **Cloudflare Zero Trust Access OIDC Identity Provider** with a reusable Australian-identity Access policy and one protected internal app.

```bash
export CLOUDFLARE_API_TOKEN="<TOKEN>"
terraform init
terraform apply \
  -var="cloudflare_account_id=<ACCOUNT_ID>" \
  -var="cloudflare_team_domain=acme-au" \
  -var="pass23_oidc_client_id=<CLIENT_ID>" \
  -var="pass23_oidc_client_secret=<CLIENT_SECRET>"
```
