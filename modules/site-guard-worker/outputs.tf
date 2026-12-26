output "script_name" {
  description = "Deployed Cloudflare Workers script name."
  value       = cloudflare_workers_script.site_guard.script_name
}

output "script_id" {
  description = "Deployed Cloudflare Workers script ID."
  value       = cloudflare_workers_script.site_guard.id
}

output "script_etag" {
  description = "ETag of the deployed Cloudflare Workers script."
  value       = cloudflare_workers_script.site_guard.etag
}

output "custom_domain_ids" {
  description = "Map of custom hostnames to Cloudflare Workers Custom Domain IDs."
  value       = { for k, domain in cloudflare_workers_custom_domain.domains : k => domain.id }
}

output "route_ids" {
  description = "Map of route patterns to Cloudflare Workers Route IDs."
  value       = { for k, route in cloudflare_workers_route.routes : k => route.id }
}

output "binding_names" {
  description = "Non-sensitive inventory of configured Worker plain_text and secret_text binding names."
  value = {
    plain_text  = local.plain_text_binding_names
    secret_text = local.secret_binding_names
  }
}
