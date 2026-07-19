variable "console_authentication" {
  description = <<-EOT
    The ACI console authentication method (resource aci_console_authentication,
    class aaaConsoleAuth, DN uni/userext/authrealm/consoleauth) — the keystone of
    this module.

    Console Authentication selects the default login realm (local, LDAP, RADIUS,
    TACACS+, RSA, or SAML) used for interactive (GUI/CLI) logins to the APIC. It is
    a fabric-wide singleton object that already exists in APIC; this resource
    manages its configuration rather than creating a new object, so it takes no
    parent DN. The minimal call (`{}`) leaves every field at the APIC-computed
    default — no realm change, no permissive posture introduced.

    object({
      annotation     = optional(string, "orchestrator:terraform") # ACI annotation marker; preserved so Terraform-managed objects are identifiable in APIC.
      name_alias     = optional(string, null)                     # Display alias shown in the APIC GUI.
      description    = optional(string, null)                     # Free-form description.
      provider_group = optional(string, null)                     # Name of the AAA provider group of remote servers to scope authentication to. null uses all servers of the realm.
      realm          = optional(string, null)                     # ldap | local | radius | rsa | saml | tacacs. null leaves the APIC-computed default.
      realm_sub_type = optional(string, null)                     # default | duo (APIC 5.0+). null leaves the APIC-computed default.
    })
  EOT

  type = object({
    annotation     = optional(string, "orchestrator:terraform")
    name_alias     = optional(string, null)
    description    = optional(string, null)
    provider_group = optional(string, null)
    realm          = optional(string, null)
    realm_sub_type = optional(string, null)
  })
  default = {}

  validation {
    condition     = var.console_authentication.realm == null || contains(["ldap", "local", "radius", "rsa", "saml", "tacacs"], var.console_authentication.realm)
    error_message = "console_authentication.realm must be one of: ldap, local, radius, rsa, saml, tacacs."
  }
  validation {
    condition     = var.console_authentication.realm_sub_type == null || contains(["default", "duo"], var.console_authentication.realm_sub_type)
    error_message = "console_authentication.realm_sub_type must be one of: default, duo."
  }
}

variable "default_authentication" {
  description = <<-EOT
    The ACI default authentication method for all logins (resource
    aci_default_authentication, class aaaDefaultAuth, DN
    uni/userext/authrealm/defaultauth). Optional — null (the default) leaves this
    fabric-wide singleton unmanaged so the module never fights APIC-computed state.

    Default Authentication is the fallback realm applied to every login method not
    explicitly overridden by a dedicated method (e.g. Console or REST/API
    authentication). Like console_authentication, it is a pre-existing APIC
    singleton — this resource modifies it rather than creating a new object, so it
    takes no parent DN.

    optional(object({
      annotation     = optional(string, "orchestrator:terraform") # ACI annotation marker.
      name_alias     = optional(string, null)                     # Display alias shown in the APIC GUI.
      description    = optional(string, null)                     # Free-form description.
      fallback_check = optional(bool, null)                       # Disable fallback to local auth when active remote servers exist. null leaves the APIC-computed default.
      provider_group = optional(string, null)                     # Name of the AAA provider group of remote servers to scope authentication to.
      realm          = optional(string, null)                     # ldap | local | radius | rsa | saml | tacacs.
      realm_sub_type = optional(string, null)                     # default | duo.
    }), null)
  EOT

  type = object({
    annotation     = optional(string, "orchestrator:terraform")
    name_alias     = optional(string, null)
    description    = optional(string, null)
    fallback_check = optional(bool, null)
    provider_group = optional(string, null)
    realm          = optional(string, null)
    realm_sub_type = optional(string, null)
  })
  default = null

  validation {
    condition     = var.default_authentication == null || var.default_authentication.realm == null || contains(["ldap", "local", "radius", "rsa", "saml", "tacacs"], var.default_authentication.realm)
    error_message = "default_authentication.realm must be one of: ldap, local, radius, rsa, saml, tacacs."
  }
  validation {
    condition     = var.default_authentication == null || var.default_authentication.realm_sub_type == null || contains(["default", "duo"], var.default_authentication.realm_sub_type)
    error_message = "default_authentication.realm_sub_type must be one of: default, duo."
  }
}

variable "authentication_properties" {
  description = <<-EOT
    AAA authentication properties and the default RADIUS authentication settings
    (resource aci_authentication_properties, classes aaaAuthRealm and aaaPingEp, DN
    uni/userext/authrealm and uni/userext/pingext). Optional — null (the default)
    leaves this fabric-wide singleton unmanaged.

    This object controls the default role assigned to remote (RADIUS/TACACS+/LDAP/
    SAML/RSA) users who authenticate without a locally-mapped role, and the
    reachability-probe cadence used to detect a failed AAA server. Like the other
    resources in this module, it is a pre-existing APIC singleton with no parent DN.

    optional(object({
      annotation      = optional(string, "orchestrator:terraform") # ACI annotation marker.
      name_alias      = optional(string, null)                     # Display alias shown in the APIC GUI.
      description     = optional(string, null)                     # Free-form description.
      def_role_policy = optional(string, null)                     # assign-default-role | no-login. Secure default (when set) is no-login: an unmapped remote user gets no access rather than a default role.
      ping_check      = optional(bool, null)                       # Enable heartbeat pings to RADIUS/TACACS+/LDAP/SAML/RSA servers for reachability.
      retries         = optional(number, null)                     # Authentication retry attempts. 0-5.
      timeout         = optional(number, null)                     # Seconds between authentication attempts. 1-60.
    }), null)
  EOT

  type = object({
    annotation      = optional(string, "orchestrator:terraform")
    name_alias      = optional(string, null)
    description     = optional(string, null)
    def_role_policy = optional(string, null)
    ping_check      = optional(bool, null)
    retries         = optional(number, null)
    timeout         = optional(number, null)
  })
  default = null

  validation {
    condition     = var.authentication_properties == null || var.authentication_properties.def_role_policy == null || contains(["assign-default-role", "no-login"], var.authentication_properties.def_role_policy)
    error_message = "authentication_properties.def_role_policy must be one of: assign-default-role, no-login."
  }
  validation {
    condition     = var.authentication_properties == null || var.authentication_properties.retries == null || (var.authentication_properties.retries >= 0 && var.authentication_properties.retries <= 5)
    error_message = "authentication_properties.retries must be between 0 and 5."
  }
  validation {
    condition     = var.authentication_properties == null || var.authentication_properties.timeout == null || (var.authentication_properties.timeout >= 1 && var.authentication_properties.timeout <= 60)
    error_message = "authentication_properties.timeout must be between 1 and 60."
  }
}

variable "global_security" {
  description = <<-EOT
    ACI Global Security — the fabric-wide password, login-block, and web-token
    policy (resource aci_global_security, classes aaaUserEp, aaaPwdProfile,
    aaaBlockLoginProfile, and pkiWebTokenData, DN uni/userext,
    uni/userext/pwdprofile, uni/userext/blockloginp, and
    uni/userext/pkiext/webtokendata). Optional — null (the default) leaves this
    fabric-wide singleton unmanaged.

    This is the strongest security lever in the module: password-strength
    enforcement, password rotation/history policy, login-attempt blocking after
    repeated failures, and web-token/GUI session timeouts. When you DO manage it,
    the object defaults are hardened beyond the ACI provider's own defaults —
    `enable_login_block` defaults to `true` here (the provider itself defaults to
    disabled) so brute-force login attempts are blocked out of the box.

    optional(object({
      annotation                 = optional(string, "orchestrator:terraform") # ACI annotation marker.
      name_alias                 = optional(string, null)                     # Display alias shown in the APIC GUI.
      description                = optional(string, null)                     # Free-form description.
      pwd_strength_check         = optional(bool, true)                       # Enforce password strength rules. Secure default: enabled.
      change_count               = optional(number, 2)                       # Password changes allowed per change_interval. 0-10.
      change_during_interval     = optional(bool, true)                      # Enforce the change_count/change_interval policy. Secure default: enabled.
      change_interval            = optional(number, 48)                      # Hours over which change_count is measured. 0-745.
      expiration_warn_time       = optional(number, 15)                      # Days before expiration that a warning is shown at login. 0-30.
      history_count              = optional(number, 5)                       # Retired passwords remembered to block reuse. 0-15.
      no_change_interval         = optional(number, 24)                      # Minimum hours between password changes. 0-745.
      block_duration             = optional(number, 60)                      # Minutes a user is blocked after max_failed_attempts. 1-1440.
      enable_login_block         = optional(bool, true)                      # Block logins after repeated failures. Secure default: enabled (the provider's own default is disabled).
      max_failed_attempts        = optional(number, 5)                       # Failed attempts before blocking. 1-15.
      max_failed_attempts_window = optional(number, 5)                       # Minutes over which max_failed_attempts is measured. 1-720.
      maximum_validity_period    = optional(number, 24)                      # Maximum web-token validity, hours. 4-24.
      session_record_flags       = optional(list(string), ["login", "logout", "refresh"]) # Subset of: login | logout | refresh.
      ui_idle_timeout_seconds    = optional(number, 1200)                    # GUI idle timeout, seconds. 60-65525.
      webtoken_timeout_seconds   = optional(number, 600)                     # Web-token timeout, seconds. 300-9600.
      relation_to_user_ep_dn     = optional(string, null)                    # Flat relation (aaaRsToUserEp) to another Global Security (aaaUserEp) object, by DN. Rarely used; leave null unless replicating settings across a multi-POD user-management endpoint.
    }), null)
  EOT

  type = object({
    annotation                 = optional(string, "orchestrator:terraform")
    name_alias                 = optional(string, null)
    description                = optional(string, null)
    pwd_strength_check         = optional(bool, true)
    change_count               = optional(number, 2)
    change_during_interval     = optional(bool, true)
    change_interval            = optional(number, 48)
    expiration_warn_time       = optional(number, 15)
    history_count              = optional(number, 5)
    no_change_interval         = optional(number, 24)
    block_duration             = optional(number, 60)
    enable_login_block         = optional(bool, true)
    max_failed_attempts        = optional(number, 5)
    max_failed_attempts_window = optional(number, 5)
    maximum_validity_period    = optional(number, 24)
    session_record_flags       = optional(list(string), ["login", "logout", "refresh"])
    ui_idle_timeout_seconds    = optional(number, 1200)
    webtoken_timeout_seconds   = optional(number, 600)
    relation_to_user_ep_dn     = optional(string, null)
  })
  default = null

  validation {
    condition     = var.global_security == null || (var.global_security.change_count >= 0 && var.global_security.change_count <= 10)
    error_message = "global_security.change_count must be between 0 and 10."
  }
  validation {
    condition     = var.global_security == null || (var.global_security.change_interval >= 0 && var.global_security.change_interval <= 745)
    error_message = "global_security.change_interval must be between 0 and 745."
  }
  validation {
    condition     = var.global_security == null || (var.global_security.expiration_warn_time >= 0 && var.global_security.expiration_warn_time <= 30)
    error_message = "global_security.expiration_warn_time must be between 0 and 30."
  }
  validation {
    condition     = var.global_security == null || (var.global_security.history_count >= 0 && var.global_security.history_count <= 15)
    error_message = "global_security.history_count must be between 0 and 15."
  }
  validation {
    condition     = var.global_security == null || (var.global_security.no_change_interval >= 0 && var.global_security.no_change_interval <= 745)
    error_message = "global_security.no_change_interval must be between 0 and 745."
  }
  validation {
    condition     = var.global_security == null || (var.global_security.block_duration >= 1 && var.global_security.block_duration <= 1440)
    error_message = "global_security.block_duration must be between 1 and 1440."
  }
  validation {
    condition     = var.global_security == null || (var.global_security.max_failed_attempts >= 1 && var.global_security.max_failed_attempts <= 15)
    error_message = "global_security.max_failed_attempts must be between 1 and 15."
  }
  validation {
    condition     = var.global_security == null || (var.global_security.max_failed_attempts_window >= 1 && var.global_security.max_failed_attempts_window <= 720)
    error_message = "global_security.max_failed_attempts_window must be between 1 and 720."
  }
  validation {
    condition     = var.global_security == null || (var.global_security.maximum_validity_period >= 4 && var.global_security.maximum_validity_period <= 24)
    error_message = "global_security.maximum_validity_period must be between 4 and 24."
  }
  validation {
    condition     = var.global_security == null || (var.global_security.ui_idle_timeout_seconds >= 60 && var.global_security.ui_idle_timeout_seconds <= 65525)
    error_message = "global_security.ui_idle_timeout_seconds must be between 60 and 65525."
  }
  validation {
    condition     = var.global_security == null || (var.global_security.webtoken_timeout_seconds >= 300 && var.global_security.webtoken_timeout_seconds <= 9600)
    error_message = "global_security.webtoken_timeout_seconds must be between 300 and 9600."
  }
  validation {
    condition = var.global_security == null || alltrue([
      for f in var.global_security.session_record_flags : contains(["login", "logout", "refresh"], f)
    ])
    error_message = "global_security.session_record_flags entries must be a subset of: login, logout, refresh."
  }
}
