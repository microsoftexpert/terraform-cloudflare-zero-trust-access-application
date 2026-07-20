# SCOPE.md — terraform-cloudflare-zero-trust-access-application

## Design intent

This module manages a Cloudflare Zero Trust **Access application** together with the **Access policies**
that gate it. An application and its policies form one access-control unit: the policies exist to protect
this application, are ordered by precedence within it, and share its lifecycle. The module creates the
policies and wires their identifiers into the application's ordered `policies` list, so the whole gate is
described and versioned in one place.

## In scope

- `cloudflare_zero_trust_access_application.this` — the Access application (single keystone).
- `cloudflare_zero_trust_access_policy.this` — one resource **per policy**, driven by `for_each` over a
  keyed map of policies. Each policy's `id` is attached to `cloudflare_zero_trust_access_application.this`
  through its `policies` list with an explicit precedence.

## Out of scope / consumed by id

- `cloudflare_zero_trust_access_group` — reusable groups referenced by `id` inside policy
  `include` / `require` / `exclude` rules; created by `terraform-cloudflare-zero-trust-access-group`.
- Identity providers — configured out of band; referenced by `id` in `allowed_idps`.

## Consumes

| Input | Type | Source module |
|---|---|---|
| account_id | string | caller |
| application | object({ name?, domain?, type, session_duration?, ... }) | caller |
| policies | map(object({ name, precedence, decision, include/exclude/require, ... })) | caller (keyed policy definitions) |
| access group ids (inside policy `include`/`require`/`exclude` rules via `group = { id = ... }`) | string | `terraform-cloudflare-zero-trust-access-group` (`id` output) |

## 🔑 Required Cloudflare API Token Permissions

- Access: Apps and Policies Read
- Access: Apps and Policies Write
- Access: Apps and Policies Revoke

## Cloudflare Prerequisites

- A Cloudflare Zero Trust organization configured for the account (a team domain).
- At least one identity provider configured (out of band) for any identity-based policy.
- Account entitlement for Zero Trust Access.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| id | Access application identifier | audit / reporting consumers |
| aud | Application audience (AUD) tag | service-token and JWT validation consumers |
| domain | The application's protected domain | operational checks |
| policy_ids | map: policy key -> policy id | audit / downstream |

## Provider gotchas

- The application `type` (`self_hosted` / `saas` / `ssh` / `vnc` / …) is set at creation and is effectively
  immutable; changing it forces replacement.
- Policy `decision` is a closed enum (`allow` / `deny` / `non_identity` / `bypass`); this suite defaults it
  to a restrictive value rather than `allow`.
- Policy order matters — precedence is carried in the application's `policies` list, so the map is keyed
  stably and precedence is assigned explicitly.
- This resource family is account-scoped in v5 (`account_id`); a `zone_id` form also exists, but this
  module models the account scope.
- All configuration is expressed as typed attributes (no HCL nested blocks); optional nested fields are
  rendered with `try(...)`.
- Some Access attributes stabilize incrementally across v5's rapid releases — verify against the live
  provider schema at authoring time.

## Design decisions

- Per this module suite's composite-module convention, the keystone is the application and policies are
  `for_each` children whose ids are wired into the application by precedence.
- Per this suite's secure-by-default convention, a policy with no explicit decision defaults to the most
  restrictive gate the resource supports, and the empty call provisions the application with no permissive
  policy by omission.
- Per this suite's secrets convention, service tokens and IdP secrets are referenced by id and never
  accepted as plaintext variables.
- Per this suite's identity convention, the application `id` is emitted first.
