# ── Keystone: console authentication ────────────────────────────────────────────
# aaaConsoleAuth, DN uni/userext/authrealm/consoleauth. A pre-existing, fabric-wide
# APIC singleton — this resource modifies its configuration rather than creating a
# new object, so it takes no parent DN and is always managed by this module.
resource "aci_console_authentication" "this" {
  annotation     = var.console_authentication.annotation
  name_alias     = var.console_authentication.name_alias
  description    = var.console_authentication.description
  provider_group = var.console_authentication.provider_group
  realm          = var.console_authentication.realm
  realm_sub_type = var.console_authentication.realm_sub_type
}

# ── Default authentication (optional singleton) ─────────────────────────────────
# aaaDefaultAuth, DN uni/userext/authrealm/defaultauth. Managed only when
# var.default_authentication is non-null, using a for_each over a single synthetic
# key rather than count — the resource has no natural key of its own, and this
# keeps addressing stable and consistent with the rest of the library's
# never-count convention.
resource "aci_default_authentication" "this" {
  for_each = var.default_authentication == null ? {} : { "default" = var.default_authentication }

  annotation     = each.value.annotation
  name_alias     = each.value.name_alias
  description    = each.value.description
  fallback_check = each.value.fallback_check == null ? null : (each.value.fallback_check ? "true" : "false")
  provider_group = each.value.provider_group
  realm          = each.value.realm
  realm_sub_type = each.value.realm_sub_type
}

# ── Authentication properties (optional singleton) ───────────────────────────────
# aaaAuthRealm / aaaPingEp, DN uni/userext/authrealm and uni/userext/pingext.
# Managed only when var.authentication_properties is non-null.
resource "aci_authentication_properties" "this" {
  for_each = var.authentication_properties == null ? {} : { "default" = var.authentication_properties }

  annotation      = each.value.annotation
  name_alias      = each.value.name_alias
  description     = each.value.description
  def_role_policy = each.value.def_role_policy
  ping_check      = each.value.ping_check == null ? null : (each.value.ping_check ? "true" : "false")
  retries         = each.value.retries == null ? null : tostring(each.value.retries)
  timeout         = each.value.timeout == null ? null : tostring(each.value.timeout)
}

# ── Global security (optional singleton) ────────────────────────────────────────
# aaaUserEp | aaaPwdProfile | aaaBlockLoginProfile | pkiWebTokenData, DN
# uni/userext | uni/userext/pwdprofile | uni/userext/blockloginp |
# uni/userext/pkiext/webtokendata. Managed only when var.global_security is
# non-null. All numeric-looking arguments are strings in the provider schema; the
# module surfaces them as number/bool for ergonomics and renders them here.
resource "aci_global_security" "this" {
  for_each = var.global_security == null ? {} : { "default" = var.global_security }

  annotation                 = each.value.annotation
  name_alias                 = each.value.name_alias
  description                = each.value.description
  pwd_strength_check         = each.value.pwd_strength_check ? "yes" : "no"
  change_count               = tostring(each.value.change_count)
  change_during_interval     = each.value.change_during_interval ? "enable" : "disable"
  change_interval            = tostring(each.value.change_interval)
  expiration_warn_time       = tostring(each.value.expiration_warn_time)
  history_count              = tostring(each.value.history_count)
  no_change_interval         = tostring(each.value.no_change_interval)
  block_duration             = tostring(each.value.block_duration)
  enable_login_block         = each.value.enable_login_block ? "enable" : "disable"
  max_failed_attempts        = tostring(each.value.max_failed_attempts)
  max_failed_attempts_window = tostring(each.value.max_failed_attempts_window)
  maximum_validity_period    = tostring(each.value.maximum_validity_period)
  session_record_flags       = each.value.session_record_flags
  ui_idle_timeout_seconds    = tostring(each.value.ui_idle_timeout_seconds)
  webtoken_timeout_seconds   = tostring(each.value.webtoken_timeout_seconds)
  relation_aaa_rs_to_user_ep = each.value.relation_to_user_ep_dn
}
