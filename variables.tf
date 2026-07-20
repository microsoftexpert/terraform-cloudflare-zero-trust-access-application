variable "account_id" {
  type        = string
  description = <<-EOT
    Identifier of the Cloudflare account this Access application belongs to.

    Per-resource scope anchor (a normal module input), not provider
    configuration. This module models the account scope.
  EOT

  validation {
    condition     = length(var.account_id) > 0
    error_message = "account_id must be a non-empty Cloudflare account identifier."
  }
}

variable "application" {
  description = <<-EOT
    The Access application (the keystone) that the policies gate.

    object({
      name             = optional(string)                 # display name
      domain           = optional(string)                 # protected domain, e.g. "app.example.com"
      type             = optional(string, "self_hosted")   # self_hosted | saas | ssh | vnc | app_launcher | warp | ...
      session_duration = optional(string)                 # e.g. "24h"
      allowed_idps     = optional(set(string))             # identity provider ids allowed
      auto_redirect_to_identity     = optional(bool)
      app_launcher_visible          = optional(bool)
      enable_binding_cookie         = optional(bool)        # bind the auth cookie to the user's IP
      http_only_cookie_attribute    = optional(bool)        # HttpOnly on the auth cookie
      same_site_cookie_attribute    = optional(string)      # "none" | "lax" | "strict"
      service_auth_401_redirect     = optional(bool)
      skip_interstitial             = optional(bool)
      options_preflight_bypass      = optional(bool)
      allow_iframe                  = optional(bool)
      custom_deny_message           = optional(string)
      custom_deny_url               = optional(string)
      custom_non_identity_deny_url  = optional(string)
      tags                = optional(set(string))           # resource-specific labels (cloudflare_zero_trust_access_application.tags)
      self_hosted_domains = optional(set(string))
      # Complex nested config passed through as-is (provider validates): saas_app, cors_headers,
      # scim_config, mfa_config, destinations, landing_page_design, footer_links, target_criteria.
      saas_app            = optional(any)
      cors_headers        = optional(any)
      scim_config         = optional(any)
      mfa_config          = optional(any)
      destinations        = optional(any)
      landing_page_design = optional(any)
      footer_links        = optional(any)
      target_criteria     = optional(any)
    })
  EOT
  type = object({
    name                         = optional(string)
    domain                       = optional(string)
    type                         = optional(string, "self_hosted")
    session_duration             = optional(string)
    allowed_idps                 = optional(set(string))
    auto_redirect_to_identity    = optional(bool)
    app_launcher_visible         = optional(bool)
    enable_binding_cookie        = optional(bool)
    http_only_cookie_attribute   = optional(bool)
    same_site_cookie_attribute   = optional(string)
    service_auth_401_redirect    = optional(bool)
    skip_interstitial            = optional(bool)
    options_preflight_bypass     = optional(bool)
    allow_iframe                 = optional(bool)
    custom_deny_message          = optional(string)
    custom_deny_url              = optional(string)
    custom_non_identity_deny_url = optional(string)
    tags                         = optional(set(string))
    self_hosted_domains          = optional(set(string))
    saas_app                     = optional(any)
    cors_headers                 = optional(any)
    scim_config                  = optional(any)
    mfa_config                   = optional(any)
    destinations                 = optional(any)
    landing_page_design          = optional(any)
    footer_links                 = optional(any)
    target_criteria              = optional(any)
  })

  validation {
    condition = contains(
      ["self_hosted", "saas", "ssh", "vnc", "app_launcher", "warp", "biso", "bookmark", "dash_sso", "infrastructure", "rdp", "mcp", "mcp_portal", "proxy_endpoint"],
      var.application.type
    )
    error_message = "application.type must be a supported Access application type (self_hosted, saas, ssh, vnc, app_launcher, ...)."
  }
}

variable "policies" {
  description = <<-EOT
    The Access policies that gate the application, keyed for for_each. Each
    policy's id is wired into the application's ordered `policies` list by its
    `precedence`. The empty default ({}) creates the application with no policy
    (which denies everyone — no permissive gate by omission).

    map(object({
      name       = string                       # policy name (REQUIRED)
      precedence = number                        # order in the app's policy list (REQUIRED; lower = higher priority)
      decision   = optional(string, "deny")       # SECURE DEFAULT "deny": allow | deny | non_identity | bypass
      include    = optional(any, [])               # OR rules (who this policy applies to) — same matcher shape as an Access group
      exclude    = optional(any, [])               # NOT rules
      require    = optional(any, [])               # AND rules
      session_duration               = optional(string)
      approval_required              = optional(bool)
      isolation_required             = optional(bool)
      purpose_justification_required = optional(bool)
      purpose_justification_prompt   = optional(string)
      connection_rules               = optional(any)
      mfa_config                     = optional(any)
      approval_groups                = optional(any)
    }))

    Rule matchers mirror the Access group module (email, email_domain, ip, geo,
    group = { id = ... }, service_token, azure_ad, okta, gsuite, saml, oidc,
    device_posture, ...). Reference reusable groups via `group = { id = module.grp.id }`.
  EOT
  type = map(object({
    name                           = string
    precedence                     = number
    decision                       = optional(string, "deny")
    include                        = optional(any, [])
    exclude                        = optional(any, [])
    require                        = optional(any, [])
    session_duration               = optional(string)
    approval_required              = optional(bool)
    isolation_required             = optional(bool)
    purpose_justification_required = optional(bool)
    purpose_justification_prompt   = optional(string)
    connection_rules               = optional(any)
    mfa_config                     = optional(any)
    approval_groups                = optional(any)
  }))
  default = {}

  validation {
    condition     = alltrue([for k, p in var.policies : contains(["allow", "deny", "non_identity", "bypass"], p.decision)])
    error_message = "each policy decision must be one of: allow, deny, non_identity, bypass."
  }

  validation {
    condition     = alltrue([for k, p in var.policies : length(p.name) > 0])
    error_message = "each policy must have a non-empty name."
  }
}
