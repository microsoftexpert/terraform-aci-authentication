# 💙 Cisco ACI **Authentication** Terraform Module

> Manage the Cisco APIC's fabric-wide AAA authentication configuration — console login realm (`aaaConsoleAuth`), default login realm (`aaaDefaultAuth`), default remote-user role policy (`aaaAuthRealm`/`aaaPingEp`), and the global password/login-block/web-token security policy (`aaaUserEp`/`aaaPwdProfile`/`aaaBlockLoginProfile`/`pkiWebTokenData`) — as one coherent, secure-by-default unit targeting `CiscoDevNet/aci ~> 2.20`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.3.0-7B42BC?logo=terraform&logoColor=white)
![Provider](https://img.shields.io/badge/CiscoDevNet%2Faci-~%3E%202.20-00BCEB?logo=cisco&logoColor=white)
![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Type](https://img.shields.io/badge/type-aggregation-8957E5)
![Resources](https://img.shields.io/badge/resources-4-2E7D32)

## 🧩 Overview

This module manages four fabric-wide AAA singleton objects as one auditable unit:

- 🔐 **Console authentication** (`aci_console_authentication.this`, always managed) — the default login realm (`local`, `ldap`, `radius`, `tacacs`, `rsa`, or `saml`) for interactive GUI/CLI logins.
- 🌐 **Default authentication** (`aci_default_authentication.this`, optional) — the fallback realm applied to every login path not otherwise overridden.
- 🧾 **Authentication properties** (`aci_authentication_properties.this`, optional) — the default role granted to unmapped remote users, and the AAA server reachability-probe cadence.
- 🛡️ **Global security** (`aci_global_security.this`, optional) — password strength/rotation policy, login-block-after-failure protection, and web-token/GUI session timeouts.

> 💡 **Why it matters:** authentication configuration is the fabric's front door. Getting it wrong either locks operators out of APIC or leaves it exposed to brute-force login attempts and weak passwords — this module keeps that front door under version control, reviewed like any other change, with defaults that never silently loosen security.

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support
in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules
actively maintained and continually improving. Thank you for being part of the community!

## 🗺️ Where this fits in the family

```mermaid
graph LR
  apic["Cisco APIC fabric (provider auth, out of band)"]:::ext
  auth["terraform-aci-authentication (this module)"]:::this
  cauth["aaaConsoleAuth - uni/userext/authrealm/consoleauth"]:::keystone
  ldap["terraform-aci-ldap"]:::sib
  radius["terraform-aci-radius"]:::sib
  tacacs["terraform-aci-tacacs"]:::sib
  saml["terraform-aci-saml"]:::sib
  rsa["terraform-aci-rsa-provider"]:::sib
  duo["terraform-aci-duo-provider-group"]:::sib
  logindom["terraform-aci-login-domain"]:::sib
  localuser["terraform-aci-local-user"]:::sib
  secdom["terraform-aci-security-domain"]:::sib

  apic -->|"provider configured by caller"| auth
  auth -->|"manages"| cauth
  ldap -->|"provider_group name (reference)"| auth
  radius -->|"provider_group name (reference)"| auth
  tacacs -->|"provider_group name (reference)"| auth
  saml -->|"provider_group name (reference)"| auth
  rsa -->|"provider_group name (reference)"| auth
  duo -->|"realm_sub_type = duo (reference)"| auth
  auth -->|"realm selects login path"| logindom
  auth -->|"def_role_policy governs"| localuser
  localuser -->|"security_domain scoping"| secdom

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef keystone fill:#0D274D,color:#fff,stroke:#0D274D;
  classDef sib fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef ext fill:#eeeeff,color:#333,stroke:#9999ff;
```

This module has no parent DN and its cross-module links are **by name, not by DN** — AAA provider groups and remote-server definitions (LDAP, RADIUS, TACACS+, SAML, RSA, Duo) are looked up by the `provider_group` / `realm_sub_type` string this module is given, not wired through a typed `relation_to_*` object. `login-domain`, `local-user`, and `security-domain` modules consume the authentication posture this module establishes conceptually, not through an emitted DN.

## 🧬 What this module builds

```mermaid
graph TD
  ca["console_authentication (always managed)"]:::in
  da["default_authentication (optional)"]:::in
  ap["authentication_properties (optional)"]:::in
  gs["global_security (optional)"]:::in

  rca["aci_console_authentication.this (keystone, aaaConsoleAuth)"]:::this
  rda["aci_default_authentication.this (aaaDefaultAuth)"]:::sib
  rap["aci_authentication_properties.this (aaaAuthRealm/aaaPingEp)"]:::sib
  rgs["aci_global_security.this (aaaUserEp/aaaPwdProfile/...)"]:::sib

  oid["output: id (DN uni/userext/authrealm/consoleauth)"]:::out
  orealm["output: realm"]:::out
  odaid["output: default_authentication_id"]:::out
  oapid["output: authentication_properties_id"]:::out
  ogsid["output: global_security_id"]:::out

  ca --> rca
  da --> rda
  ap --> rap
  gs --> rgs

  rca --> oid
  rca --> orealm
  rda --> odaid
  rap --> oapid
  rgs --> ogsid

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef sib fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef in fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef out fill:#eeeeff,color:#333,stroke:#9999ff;
```

**Resource inventory**

| Resource | Name | Cardinality | Role |
|---|---|---|---|
| `aci_console_authentication` | `this` | 1 (keystone, always managed) | Default console (GUI/CLI) login realm (`aaaConsoleAuth`). |
| `aci_default_authentication` | `this` | 0 or 1 (`for_each`, optional) | Fabric-wide fallback login realm (`aaaDefaultAuth`). |
| `aci_authentication_properties` | `this` | 0 or 1 (`for_each`, optional) | Default role for unmapped remote users; AAA reachability probe (`aaaAuthRealm`/`aaaPingEp`). |
| `aci_global_security` | `this` | 0 or 1 (`for_each`, optional) | Password/login-block/web-token security policy (`aaaUserEp` et al.). |

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.3.0` (uses `optional()` object defaults) |
| Provider | `CiscoDevNet/aci ~> 2.20` |
| Provider block | **None in this module** — the caller configures and authenticates the provider out of band. |
| Scope | None — all four objects are fabric-wide singletons directly under `uni/userext` (no parent DN). |

**Schema notes that bite** (verified live against the provider schema's own validator):

- 🔒 **All four resources are pre-existing APIC singletons.** The provider's own docs state "Users cannot create more than one instance" for each — Terraform modifies the object in place; removing the resource from state does not delete it from APIC, it stops managing it.
- ⚠️ **Numeric-looking arguments are strings in this provider.** `retries`, `timeout`, `change_count`, `change_interval`, `block_duration`, `max_failed_attempts`, `max_failed_attempts_window`, `maximum_validity_period`, `ui_idle_timeout_seconds`, and `webtoken_timeout_seconds` are all schema-typed `string`, not `number`. This module accepts `number` for ergonomics and renders `tostring(...)` in `main.tf`.
- ⚠️ **Boolean-style knobs use different string pairs per field** — confirmed live: `fallback_check` and `ping_check` accept `"true"`/`"false"`; `pwd_strength_check` accepts `"yes"`/`"no"`; `change_during_interval` and `enable_login_block` accept `"enable"`/`"disable"`. This module surfaces all four as `bool` and renders the correct pair per field.
- ℹ️ **`aci_global_security` is a classic (SDKv2) resource.** Its one cross-object link, `relation_aaa_rs_to_user_ep`, is a flat string DN attribute (not a typed `relation_to_*` nested object) — modeled here as `relation_to_user_ep_dn`.
- ℹ️ **No `parent_dn` on any of the four resources.** Each has a fixed, class-defined DN under `uni/userext` — this module takes no parent-DN variable at all.
- ⚠️ **A remote-realm change takes effect immediately on apply.** Changing `console_authentication.realm` or `default_authentication.realm` to `ldap`/`radius`/`tacacs`/`rsa`/`saml` before that server is reachable and correctly configured can lock out interactive logins; `local` remains the safety net.

## 🔑 Required APIC Roles & Privileges

- **Console / default authentication realm changes:** the `admin` role (or a custom role with **aaa** domain **write** privilege), scoped to the `all` security domain — these are fabric-wide login settings, not tenant-scoped.
- **Authentication properties (default role policy):** the `admin` role — this setting determines the privilege unmapped remote users receive fabric-wide.
- **Global security (password/login-block/web-token policy):** the `admin` role — this is the fabric's core security posture and should be change-controlled accordingly.

The module never sees a credential — authentication is a provider/caller concern supplied out of band.

## Cisco ACI Prerequisites

- A reachable Cisco APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, with the provider configured and authenticated by the caller.
- In production, the provider should be configured with `insecure = false` and proper CA trust.
- Any AAA provider group or remote server referenced by `provider_group` must already exist in APIC — this module does not create AAA servers or provider groups.
- Before switching the console or default realm to a remote method, verify that method's servers are reachable and correctly configured, to avoid an interactive-login lockout.

## 📁 Module Structure

```
terraform-aci-authentication/
├── providers.tf     # terraform{} + required_providers (aci ~> 2.20); no provider block
├── variables.tf     # console_authentication (keystone) + 3 optional companion objects
├── main.tf          # aci_console_authentication.this (keystone) + 3 optional for_each singletons
├── outputs.tf        # id (the DN) first, then realm and the 3 conditional companion DNs
├── README.md        # this document
├── SCOPE.md         # cross-module contract (scope, consumes/emits, roles, prerequisites)
├── LICENSE          # MIT
└── .gitignore       # canonical library ignore set
```

## ⚙️ Quick Start

```hcl
# The caller configures the provider (authentication is out of band).
provider "aci" {
  # username / password, or private_key + cert_name for signature auth;
  # url = "https://apic.example.com"; set insecure = false in production.
}

module "authentication" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-authentication.git?ref=v1.0.0"

  console_authentication = {
    realm = "local"
  }
}
```

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Typical source |
|---|---|---|
| `console_authentication` | `object({...})` | caller (defaults to `{}` — keystone always managed) |
| `default_authentication` | `optional(object({...}), null)` | caller |
| `authentication_properties` | `optional(object({...}), null)` | caller |
| `global_security` | `optional(object({...}), null)` | caller |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | Console authentication DN (`uni/userext/authrealm/consoleauth`) | audit / composition |
| `realm` | Configured console authentication realm, if set | audit |
| `default_authentication_id` | DN of the default authentication object, if managed | audit |
| `authentication_properties_id` | DN of the authentication properties object, if managed | audit |
| `global_security_id` | DN of the global security object, if managed | audit |

## 📚 Example Library

<details><summary><strong>1 · Minimal — console realm only, everything else untouched</strong></summary>

```hcl
module "authentication" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-authentication.git?ref=v1.0.0"

  console_authentication = {}
}
```

> 💡 The minimal call manages only the console authentication object, and leaves every field at the APIC-computed default. `default_authentication`, `authentication_properties`, and `global_security` all default to `null` — unmanaged.
</details>

<details><summary><strong>2 · Explicit local console realm</strong></summary>

```hcl
module "authentication" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-authentication.git?ref=v1.0.0"

  console_authentication = {
    realm = "local"
  }
}
```

> ℹ️ Setting `realm = "local"` explicitly is a safe, auditable statement of intent even when it matches the APIC default — it prevents an unnoticed drift to a remote realm.
</details>

<details><summary><strong>3 · Console login via an LDAP provider group</strong></summary>

```hcl
module "authentication" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-authentication.git?ref=v1.0.0"

  console_authentication = {
    realm          = "ldap"
    provider_group = "corp-ldap-group"
  }
}
```

> ⚠️ Verify the `corp-ldap-group` AAA provider group and its LDAP servers are reachable and correctly configured **before** applying this change — a bad LDAP configuration can lock out interactive console logins.
</details>

<details><summary><strong>4 · Duo-backed realm sub-type</strong></summary>

```hcl
module "authentication" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-authentication.git?ref=v1.0.0"

  console_authentication = {
    realm          = "local"
    realm_sub_type = "duo"
  }
}
```

> ℹ️ `realm_sub_type = "duo"` is supported on APIC 5.0 and later — confirm fabric version compatibility before applying.
</details>

<details><summary><strong>5 · Default (fallback) authentication realm</strong></summary>

```hcl
module "authentication" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-authentication.git?ref=v1.0.0"

  console_authentication = { realm = "local" }
  default_authentication = {
    realm          = "radius"
    provider_group = "corp-radius-group"
  }
}
```

> 💡 `default_authentication` covers every login path not explicitly overridden by console/REST-API-specific realm settings — keep it in sync with `console_authentication` unless you deliberately want them to diverge.
</details>

<details><summary><strong>6 · Disabling fallback to local auth</strong></summary>

```hcl
module "authentication" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-authentication.git?ref=v1.0.0"

  console_authentication = { realm = "local" }
  default_authentication = {
    realm          = "tacacs"
    provider_group = "corp-tacacs-group"
    fallback_check = false
  }
}
```

> 🔒 `fallback_check = false` disables silent fallback to local authentication when the remote servers are unreachable. Only disable fallback once you have verified remote-server reachability and have an out-of-band recovery path (e.g. console access) — otherwise a remote-AAA outage can lock out every login.
</details>

<details><summary><strong>7 · Default role policy for unmapped remote users</strong></summary>

```hcl
module "authentication" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-authentication.git?ref=v1.0.0"

  console_authentication = { realm = "local" }
  authentication_properties = {
    def_role_policy = "no-login"
  }
}
```

> 🔒 `def_role_policy = "no-login"` is the secure choice: a remote user who authenticates but has no explicit local role mapping gets no access, rather than a default role. Use `"assign-default-role"` only if you understand and accept the implicit-access model.
</details>

<details><summary><strong>8 · AAA server reachability probe tuning</strong></summary>

```hcl
module "authentication" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-authentication.git?ref=v1.0.0"

  console_authentication = { realm = "local" }
  authentication_properties = {
    ping_check = true
    retries    = 2
    timeout    = 10
  }
}
```

> ℹ️ `ping_check` enables heartbeat probes to RADIUS/TACACS+/LDAP/SAML/RSA servers so APIC can detect a failed server and fail over faster than waiting for a login-time timeout.
</details>

<details><summary><strong>9 · Global security — minimal opt-in (secure defaults apply)</strong></summary>

```hcl
module "authentication" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-authentication.git?ref=v1.0.0"

  console_authentication = { realm = "local" }
  global_security         = {}
}
```

> 💡 An empty `global_security = {}` still manages the object — with this suite's hardened defaults: password-strength checking on, login blocking **enabled** after 5 failed attempts within 5 minutes (the ACI provider's own default is disabled), and the documented ACI defaults for every other field.
</details>

<details><summary><strong>10 · Stricter password rotation and history</strong></summary>

```hcl
module "authentication" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-authentication.git?ref=v1.0.0"

  console_authentication = { realm = "local" }
  global_security = {
    change_count       = 1
    change_interval    = 24
    history_count      = 12
    no_change_interval = 24
  }
}
```

> ℹ️ Tightens password rotation to one change per 24 hours and remembers 12 prior passwords to block reuse — align these with your organization's password policy.
</details>

<details><summary><strong>11 · Tighter login-block posture</strong></summary>

```hcl
module "authentication" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-authentication.git?ref=v1.0.0"

  console_authentication = { realm = "local" }
  global_security = {
    enable_login_block         = true
    max_failed_attempts        = 3
    max_failed_attempts_window = 5
    block_duration              = 120
  }
}
```

> 🔒 Blocks a user after 3 failed attempts within 5 minutes, for 120 minutes — stricter than this module's own hardened default (5 attempts / 5 minutes / 60 minutes). Balance against your help-desk's account-unlock capacity.
</details>

<details><summary><strong>12 · Session and web-token timeout tuning</strong></summary>

```hcl
module "authentication" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-authentication.git?ref=v1.0.0"

  console_authentication = { realm = "local" }
  global_security = {
    ui_idle_timeout_seconds  = 600
    webtoken_timeout_seconds = 300
    maximum_validity_period  = 8
  }
}
```

> ℹ️ Shortens the GUI idle timeout to 10 minutes and the web-token lifetime to 5 minutes/8 hours maximum — a common hardening step for regulated environments.
</details>

<details><summary><strong>13 · Session recording scope</strong></summary>

```hcl
module "authentication" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-authentication.git?ref=v1.0.0"

  console_authentication = { realm = "local" }
  global_security = {
    session_record_flags = ["login", "logout"]
  }
}
```

> ℹ️ Narrows session recording to login/logout events only, omitting `refresh` — the default records all three.
</details>

<details><summary><strong>14 · Fully-configured authentication posture</strong></summary>

```hcl
module "authentication" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-authentication.git?ref=v1.0.0"

  console_authentication = {
    realm       = "local"
    name_alias  = "console-auth"
    description = "Console login realm — managed by network platform team"
  }

  default_authentication = {
    realm          = "tacacs"
    provider_group = "corp-tacacs-group"
    fallback_check = false
  }

  authentication_properties = {
    def_role_policy = "no-login"
    ping_check      = true
    retries         = 2
    timeout         = 10
  }

  global_security = {
    pwd_strength_check          = true
    change_count                = 1
    change_interval             = 24
    history_count                = 12
    enable_login_block          = true
    max_failed_attempts         = 3
    max_failed_attempts_window  = 5
    block_duration               = 120
    ui_idle_timeout_seconds     = 600
    webtoken_timeout_seconds    = 300
  }
}
```

</details>

<details><summary><strong>15 · 🏗️ End-to-end composition — tenant → local-user → security-domain → authentication</strong></summary>

```hcl
provider "aci" {
  # configured + authenticated by the caller; insecure = false in production
}

# 1) The tenant this fabric's applications live under (unrelated to auth scope,
#    but present so security-domain / local-user modules have a real target).
module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"
  tenant = { name = "core-prod" }
}

# 2) A security domain scoping which tenants a role can touch.
module "security_domain" {
  source          = "git::https://github.com/microsoftexpert/terraform-aci-security-domain.git?ref=v1.0.0"
  security_domain = { name = "network-platform" }
}

# 3) A local user mapped into that security domain (the "assign-default-role"
#    alternative to relying on unmapped-remote-user defaults).
module "local_user" {
  source     = "git::https://github.com/microsoftexpert/terraform-aci-local-user.git?ref=v1.0.0"
  local_user = { name = "svc-terraform" }
}

# 4) This module — the fabric's AAA authentication posture, referencing the
#    security domain's remote-AAA provider group by name (owned by the ldap/
#    radius/tacacs module, not this one).
module "authentication" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-authentication.git?ref=v1.0.0"

  console_authentication = { realm = "local" }
  default_authentication = {
    realm          = "tacacs"
    provider_group = "corp-tacacs-group"
  }
  authentication_properties = {
    def_role_policy = "no-login"
  }
  global_security = {
    enable_login_block  = true
    max_failed_attempts = 3
  }
}

output "console_auth_dn" { value = module.authentication.id }
```

> 🏗️ The tenant, security domain, and local user establish *who* can log in and *what* they can touch; this module establishes *how* they authenticate and *how hard* it is to brute-force that door. Together they form the fabric's complete AAA posture.
</details>

## 📥 Inputs

| Name | Type | Required | Default | Description |
|---|---|:--:|---|---|
| `console_authentication` | `object({...})` | No | `{}` | Console login realm — keystone, always managed. |
| `default_authentication` | `optional(object({...}), null)` | No | `null` | Fallback login realm — unmanaged unless set. |
| `authentication_properties` | `optional(object({...}), null)` | No | `null` | Default remote-user role policy — unmanaged unless set. |
| `global_security` | `optional(object({...}), null)` | No | `null` | Password/login-block/web-token policy — unmanaged unless set. |

<details><summary><strong>Full input schema (from <code>variables.tf</code>)</strong></summary>

```hcl
variable "console_authentication" {
  type = object({
    annotation     = optional(string, "orchestrator:terraform")
    name_alias     = optional(string, null)
    description    = optional(string, null)
    provider_group = optional(string, null)
    realm          = optional(string, null)   # ldap | local | radius | rsa | saml | tacacs
    realm_sub_type = optional(string, null)   # default | duo
  })
  default = {}
}

variable "default_authentication" {
  type = object({
    annotation     = optional(string, "orchestrator:terraform")
    name_alias     = optional(string, null)
    description    = optional(string, null)
    fallback_check = optional(bool, null)
    provider_group = optional(string, null)
    realm          = optional(string, null)
    realm_sub_type = optional(string, null)
  })
  default = null # optional(object({...}), null)
}

variable "authentication_properties" {
  type = object({
    annotation      = optional(string, "orchestrator:terraform")
    name_alias      = optional(string, null)
    description     = optional(string, null)
    def_role_policy = optional(string, null)  # assign-default-role | no-login
    ping_check      = optional(bool, null)
    retries         = optional(number, null)  # 0-5
    timeout         = optional(number, null)  # 1-60
  })
  default = null # optional(object({...}), null)
}

variable "global_security" {
  type = object({
    annotation                 = optional(string, "orchestrator:terraform")
    name_alias                 = optional(string, null)
    description                = optional(string, null)
    pwd_strength_check         = optional(bool, true)
    change_count               = optional(number, 2)      # 0-10
    change_during_interval     = optional(bool, true)
    change_interval            = optional(number, 48)      # 0-745
    expiration_warn_time       = optional(number, 15)      # 0-30
    history_count              = optional(number, 5)       # 0-15
    no_change_interval         = optional(number, 24)      # 0-745
    block_duration             = optional(number, 60)      # 1-1440
    enable_login_block         = optional(bool, true)      # this suite's hardened default
    max_failed_attempts        = optional(number, 5)       # 1-15
    max_failed_attempts_window = optional(number, 5)       # 1-720
    maximum_validity_period    = optional(number, 24)      # 4-24
    session_record_flags       = optional(list(string), ["login", "logout", "refresh"])
    ui_idle_timeout_seconds    = optional(number, 1200)    # 60-65525
    webtoken_timeout_seconds   = optional(number, 600)     # 300-9600
    relation_to_user_ep_dn     = optional(string, null)
  })
  default = null # optional(object({...}), null)
}
```

</details>

## 🧾 Outputs

| Output | Description | Notes |
|---|---|---|
| `id` | Console authentication DN (`uni/userext/authrealm/consoleauth`) | Primary reference; always present. |
| `realm` | Configured console authentication realm | May be `null` if unset (APIC-computed default applies). |
| `default_authentication_id` | DN of the default authentication object | `null` unless `default_authentication` is set. |
| `authentication_properties_id` | DN of the authentication properties object | `null` unless `authentication_properties` is set. |
| `global_security_id` | DN of the global security object | `null` unless `global_security` is set. |

## 🧠 Architecture Notes

- **One always-on keystone, three optional companions.** `aci_console_authentication.this` has no toggle — it is a singleton this module always manages, matching the tenant exemplar's "one keystone" convention. The other three resources use `for_each` over a single synthetic key (`{"default" = var.x}` or `{}`) rather than `count`, keeping every resource address stable (`aci_global_security.this["default"]`) regardless of whether other companions are enabled.
- **String-typed numeric and boolean fields.** The live provider schema types every numeric-looking and boolean-looking argument across all four resources as `string`. This module exposes `number`/`bool` at the boundary for type safety and ergonomics, and performs the `tostring(...)` / ternary conversion in `main.tf` — the same pattern the bridge-domain module uses for its `yes`/`no` fields, extended here to three different string-pair conventions (`"true"/"false"`, `"yes"/"no"`, `"enable"/"disable"`) confirmed live per field.
- **No DN composition.** Unlike tenant-scoped modules, none of these four objects has a parent DN, and the one cross-object link (`aci_global_security`'s `relation_aaa_rs_to_user_ep`) is a flat string DN to another Global Security instance — a rare, multi-instance scenario modeled as `relation_to_user_ep_dn` rather than a typed relation.
- **Hardened, not just default-preserving.** Where the ACI provider's own default is measurably less safe for a regulated environment (`enable_login_block` defaults to `disable` in the provider), this module's default flips it to the safer posture (`true`/`enable`). Every other `global_security` field default matches the ACI provider's documented default exactly — this module does not invent defaults where the provider's own are already reasonable.
- **Never fights computed state.** Fields left `null` (e.g. `console_authentication.realm`, `authentication_properties.retries`) are passed through as `null`, letting the provider/APIC's own computed value stand rather than forcing a spurious diff.

## 🧱 Design Principles

| Concern | Secure default | How to opt out (deliberately) |
|---|---|---|
| `console_authentication.realm` / `default_authentication.realm` | `null` — no realm change forced; APIC's existing configuration stands | Set explicitly to `local`/`ldap`/`radius`/`tacacs`/`rsa`/`saml`. |
| `authentication_properties.def_role_policy` | `null` (APIC default); this suite recommends `no-login` when set | Set `"assign-default-role"` only with a clear understanding of the implicit-access model. |
| `global_security.enable_login_block` | `true` — brute-force login blocking is on (the ACI provider's own default is `disable`) | Set `false` explicitly; document the exception. |
| `global_security.pwd_strength_check` | `true` — password strength enforced (matches the ACI provider default) | Set `false` explicitly; not recommended. |
| `global_security` / `default_authentication` / `authentication_properties` (whole objects) | `null` — unmanaged; this module never silently takes over fabric-wide security policy | Set the object (even `{}`) to opt in. |
| Transport (provider) | This suite instructs callers to set `insecure = false` with CA trust | The provider default is `insecure = true`; do not keep it as a steady state. |
| Secrets | None accepted or emitted | n/a — this module carries no secret material; AAA server keys are provisioned out of band by their own modules. |

## 🚀 Runbook

```bash
# From the module directory (offline, no credentials, no backend):
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the module by immutable tag: `?ref=v1.0.0` — never a branch.
- This module is plan-only from the library's perspective. A human runs `terraform plan` / `apply` against a sub-production APIC from their own pipeline, with a login scoped to the permissions above. Because these objects govern login itself, apply changes during a change window with an out-of-band (console/serial) recovery path available.

## 🧪 Testing

The offline proof gate for this module:

- ✅ `terraform validate` — parses the module, resolves all four object types, runs every enum/range validation, and confirms every argument exists in the provider schema.
- ✅ `terraform fmt -check` — canonical formatting.
- ⛔ **Not exercised offline** (only a real `plan` / `apply` against an APIC covers these): whether a referenced `provider_group` or remote AAA server actually exists and is reachable, and whether a realm change would lock out the applying session.

## 💬 Example Output

```text
$ terraform output
id                            = "uni/userext/authrealm/consoleauth"
realm                         = "local"
default_authentication_id     = "uni/userext/authrealm/defaultauth"
authentication_properties_id  = "uni/userext/authrealm"
global_security_id            = "uni/userext"
```

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `console_authentication.realm must be one of: ldap, local, radius, rsa, saml, tacacs` | Invalid `realm` value | Use one of the six documented realms. |
| `authentication_properties.retries must be between 0 and 5` | `retries` outside the documented range | Use a value from 0-5. |
| `global_security.max_failed_attempts must be between 1 and 15` | Value outside the documented range | Use a value from 1-15. |
| Interactive logins fail immediately after applying a realm change | The new remote realm's servers are unreachable or misconfigured | Verify server reachability before the change; use an out-of-band (console) session to revert `realm` to `local`. |
| Locked out after enabling `enable_login_block` with a low `max_failed_attempts` | Failed-attempt threshold too aggressive for normal operator error | Raise `max_failed_attempts` / `max_failed_attempts_window`, or wait out `block_duration`; use an out-of-band session to adjust. |
| `Post ... 401` / authentication error | Provider not configured or wrong credentials | Configure the `aci` provider with valid credentials and `url`; prefer signature auth for automation. |
| TLS verification error against the APIC | `insecure = false` (correct) but no CA trust | Install the APIC's CA chain in the caller's trust store rather than reverting to `insecure = true`. |

## 🔗 Related Docs

- Cisco ACI provider — [`aci_console_authentication`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/console_authentication)
- Cisco ACI provider — [`aci_default_authentication`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/default_authentication)
- Cisco ACI provider — [`aci_authentication_properties`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/authentication_properties)
- Cisco ACI provider — [`aci_global_security`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/global_security)
- Cisco APIC object model — classes `aaaConsoleAuth`, `aaaDefaultAuth`, `aaaAuthRealm`, `aaaPingEp`, `aaaUserEp`, `aaaPwdProfile`, `aaaBlockLoginProfile`, `pkiWebTokenData`.
- Sibling modules: `terraform-aci-ldap`, `terraform-aci-radius`, `terraform-aci-tacacs`, `terraform-aci-saml`, `terraform-aci-rsa-provider`, `terraform-aci-duo-provider-group`, `terraform-aci-login-domain`, `terraform-aci-local-user`, `terraform-aci-security-domain`.
- This module's `SCOPE.md` — the cross-module contract.

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
