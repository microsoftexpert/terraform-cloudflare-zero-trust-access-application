# ── Children: the gating Access policies ───────────────────────────────────────
# for_each over the keyed policies map (never count). Each policy is account-
# scoped; its id is wired into the keystone application below by precedence.
resource "cloudflare_zero_trust_access_policy" "this" {
  for_each = var.policies

  account_id = var.account_id
  name       = each.value.name
  decision   = each.value.decision

  include = length(try(each.value.include, [])) > 0 ? each.value.include : null
  exclude = length(try(each.value.exclude, [])) > 0 ? each.value.exclude : null
  require = length(try(each.value.require, [])) > 0 ? each.value.require : null

  session_duration               = try(each.value.session_duration, null)
  approval_required              = try(each.value.approval_required, null)
  isolation_required             = try(each.value.isolation_required, null)
  purpose_justification_required = try(each.value.purpose_justification_required, null)
  purpose_justification_prompt   = try(each.value.purpose_justification_prompt, null)
  connection_rules               = try(each.value.connection_rules, null)
  mfa_config                     = try(each.value.mfa_config, null)
  approval_groups                = try(each.value.approval_groups, null)
}

# ── Keystone: the Access application ───────────────────────────────────────────
# The application references its policies (created above) by id and precedence,
# so the whole gate is described and ordered in one place.
resource "cloudflare_zero_trust_access_application" "this" {
  account_id       = var.account_id
  name             = try(var.application.name, null)
  domain           = try(var.application.domain, null)
  type             = var.application.type
  session_duration = try(var.application.session_duration, null)

  allowed_idps                 = try(var.application.allowed_idps, null)
  auto_redirect_to_identity    = try(var.application.auto_redirect_to_identity, null)
  app_launcher_visible         = try(var.application.app_launcher_visible, null)
  enable_binding_cookie        = try(var.application.enable_binding_cookie, null)
  http_only_cookie_attribute   = try(var.application.http_only_cookie_attribute, null)
  same_site_cookie_attribute   = try(var.application.same_site_cookie_attribute, null)
  service_auth_401_redirect    = try(var.application.service_auth_401_redirect, null)
  skip_interstitial            = try(var.application.skip_interstitial, null)
  options_preflight_bypass     = try(var.application.options_preflight_bypass, null)
  allow_iframe                 = try(var.application.allow_iframe, null)
  custom_deny_message          = try(var.application.custom_deny_message, null)
  custom_deny_url              = try(var.application.custom_deny_url, null)
  custom_non_identity_deny_url = try(var.application.custom_non_identity_deny_url, null)
  tags                         = try(var.application.tags, null)
  self_hosted_domains          = try(var.application.self_hosted_domains, null)

  saas_app            = try(var.application.saas_app, null)
  cors_headers        = try(var.application.cors_headers, null)
  scim_config         = try(var.application.scim_config, null)
  mfa_config          = try(var.application.mfa_config, null)
  destinations        = try(var.application.destinations, null)
  landing_page_design = try(var.application.landing_page_design, null)
  footer_links        = try(var.application.footer_links, null)
  target_criteria     = try(var.application.target_criteria, null)

  # Wire each managed policy into the application, ordered by its precedence.
  policies = length(var.policies) > 0 ? [
    for k, p in cloudflare_zero_trust_access_policy.this : {
      id         = p.id
      precedence = var.policies[k].precedence
    }
  ] : null
}
