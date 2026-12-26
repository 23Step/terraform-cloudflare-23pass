output "access_oidc" {
  description = "Cloudflare Zero Trust Access OIDC IdP, policy, applications, and callback URI."
  value       = module.pass23_cloudflare.access_oidc
}

output "site_guard_worker" {
  description = "Deployed Cloudflare Site Guard Worker metadata and binding names."
  value       = module.pass23_cloudflare.site_guard_worker
}
