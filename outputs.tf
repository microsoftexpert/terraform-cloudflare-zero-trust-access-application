output "id" {
  description = "Access application identifier (primary cross-module reference)."
  value       = cloudflare_zero_trust_access_application.this.id
}

output "account_id" {
  description = "Account the application belongs to (echoed for composition)."
  value       = var.account_id
}

output "aud" {
  description = "Application audience (AUD) tag — used for service-token and JWT validation."
  value       = cloudflare_zero_trust_access_application.this.aud
}

output "domain" {
  description = "The application's protected domain."
  value       = cloudflare_zero_trust_access_application.this.domain
}

output "policy_ids" {
  description = "Map of policy key => the managed cloudflare_zero_trust_access_policy resource id."
  value       = { for k, p in cloudflare_zero_trust_access_policy.this : k => p.id }
}
