# SCOPE.md — terraform-aci-authentication

## Design intent

This module manages the Cisco APIC's fabric-wide **AAA authentication configuration** as one coherent,
reviewable unit: which login realm the console uses, the fallback realm for every other login path, the
default role granted to unmapped remote users, and the fabric's password/login-block/web-token security
policy. Each of the four objects in scope is a **pre-existing, fabric-wide APIC singleton** — none is
created fresh and none nests under another's Distinguished Name (each has its own fixed path under
`uni/userext`). They are grouped into one module not because one is the structural parent of the others,
but because together they answer a single operational question — "how does this fabric authenticate and
protect its logins?" — and are almost always reviewed and changed together. The keystone,
`aci_console_authentication`, anchors the module and is always managed; the other three are optional
companions, each toggled independently so a caller can manage only the slice they own.

## In scope

- `aci_console_authentication.this` — the keystone. The default login realm for interactive (GUI/CLI)
  console logins (`aaaConsoleAuth`, DN `uni/userext/authrealm/consoleauth`). Always managed.
- `aci_default_authentication.this` — the fabric-wide fallback login realm for every login path not
  otherwise overridden (`aaaDefaultAuth`, DN `uni/userext/authrealm/defaultauth`). Managed only when
  `default_authentication` is non-null.
- `aci_authentication_properties.this` — the default role policy for unmapped remote users and the AAA
  server reachability-probe cadence (`aaaAuthRealm` / `aaaPingEp`, DN `uni/userext/authrealm` and
  `uni/userext/pingext`). Managed only when `authentication_properties` is non-null.
- `aci_global_security.this` — the fabric's password-strength, rotation, login-block, and web-token/session
  timeout policy (`aaaUserEp` / `aaaPwdProfile` / `aaaBlockLoginProfile` / `pkiWebTokenData`, DN
  `uni/userext`, `uni/userext/pwdprofile`, `uni/userext/blockloginp`, `uni/userext/pkiext/webtokendata`).
  Managed only when `global_security` is non-null.

## Out of scope / consumed by DN

- The remote AAA provider groups and individual RADIUS/TACACS+/LDAP/SAML/RSA servers referenced by
  `provider_group` (by name) or `realm` are owned by their own dedicated modules/resources and are
  consumed here only by name/string reference.
- The optional `relation_to_user_ep_dn` on `global_security` references another Global Security
  (`aaaUserEp`) object's DN — a rare, multi-instance replication scenario — and is consumed by DN string,
  not managed here.
- Login-domain (`apic:MyDomain\\user`) definitions and per-domain realm selection are a separate AAA
  construct, not modeled by this module.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `console_authentication` | `object({...})` | caller (defaults to `{}` — the keystone is always managed) |
| `default_authentication` | `optional(object({...}), null)` | caller |
| `authentication_properties` | `optional(object({...}), null)` | caller |
| `global_security` | `optional(object({...}), null)` | caller |

This module is fabric-scoped and takes **no** parent DN — all four objects live at fixed paths under
`uni/userext`, and it never takes credentials or the APIC URL (those are provider/caller configuration).

## 🔑 Required APIC Roles & Privileges

- **Console / default authentication realm changes:** the `admin` role (or a custom role with
  **aaa** domain **write** privilege), scoped to the `all` security domain — these are fabric-wide login
  settings, not tenant-scoped.
- **Authentication properties (default role policy):** the `admin` role — this setting determines the
  privilege unmapped remote users receive fabric-wide, so it is treated as a high-sensitivity, `all`-domain
  write.
- **Global security (password/login-block/web-token policy):** the `admin` role — this is the fabric's
  core security posture and should be change-controlled accordingly.

## Cisco ACI Prerequisites

- A reachable APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, configured and
  authenticated by the caller (never in this module); in production, `insecure = false` with proper CA
  trust.
- Any AAA provider group or remote server referenced by `provider_group` must already exist in APIC (this
  module does not create AAA servers or provider groups).
- Changing the default or console realm to a remote method (`ldap`, `radius`, `tacacs`, `rsa`, `saml`)
  requires that method's servers to be reachable and correctly configured **before** the change is applied,
  to avoid locking out interactive logins.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | Console authentication DN (`uni/userext/authrealm/consoleauth`) | audit / composition |
| `realm` | The configured console authentication realm, if set | audit |
| `default_authentication_id` | DN of the default authentication object, if managed; `null` otherwise | audit |
| `authentication_properties_id` | DN of the authentication properties object, if managed; `null` otherwise | audit |
| `global_security_id` | DN of the global security object, if managed; `null` otherwise | audit |

## Provider gotchas

- All four resources are **singletons that already exist in APIC** — "Users cannot create more than one
  instance" per the provider's own documentation. Terraform manages (modifies) the existing object; it is
  never destroyed by an ordinary `terraform destroy` in the sense of disappearing from APIC, only reset to
  provider-computed defaults when the resource is removed from state.
- **Numeric-looking arguments are strings in this provider's schema** (`retries`, `timeout`, `change_count`,
  `change_interval`, `block_duration`, `max_failed_attempts`, `ui_idle_timeout_seconds`,
  `webtoken_timeout_seconds`, etc.) — the provider does not expose them as HCL numbers. This module accepts
  `number` for ergonomics and renders `tostring(...)` in `main.tf`.
- **Boolean-style knobs are plain strings, and the string pair varies by resource** — confirmed live against
  the provider's validator: `fallback_check` / `ping_check` use `"true"`/`"false"`, while
  `pwd_strength_check` uses `"yes"`/`"no"`, and `change_during_interval` / `enable_login_block` use
  `"enable"`/`"disable"`. The module surfaces all of these as `bool` and renders the resource-specific pair.
- `aci_global_security` is a classic (SDKv2) resource: its cross-object link (`relation_aaa_rs_to_user_ep`)
  is a flat string DN attribute, not a typed `relation_to_*` object — modeled here as
  `relation_to_user_ep_dn`.
- All four resources are **fabric-scoped and take no `parent_dn`** — none of the provider docs' `Argument
  Reference` sections expose a `parent_dn` or `tenant_dn` attribute; the DN is fixed by class.
- Changing `console_authentication.realm` or `default_authentication.realm` to a remote method takes effect
  immediately on apply — verify remote-server reachability first to avoid an interactive-login lockout;
  local-user (`realm = "local"`) access is the safety net.

## Design decisions

- Per this module suite's convention for fabric-wide singleton objects, the keystone
  (`aci_console_authentication.this`) is always managed and its `id` is emitted first; the three optional
  companions use `for_each` over a single synthetic key (never `count`) so each is toggled independently
  without disturbing the others' addressing.
- Per this suite's secure-by-default convention, the minimal call (`console_authentication = {}`, the other
  three left `null`) touches only the console realm object and changes nothing — the safe, no-op object.
  When a caller opts into `global_security`, this module's own defaults hardening
  `enable_login_block = true` (the provider's own default is disabled) reflect this suite's
  regulated-financial-institution posture; every other `global_security` default matches the ACI provider's
  documented default.
- Per this suite's type-is-the-contract convention, every closed enum (`realm`, `realm_sub_type`,
  `def_role_policy`, `session_record_flags`) and every documented numeric range is validated at plan time,
  verified against the live provider schema's own validator.
- Per this suite's scope convention, none of the four objects takes a parent DN or provider configuration —
  each is addressed by a fixed, class-defined DN under `uni/userext`.
