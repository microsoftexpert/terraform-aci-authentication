output "id" {
  description = <<-EOT
    Distinguished Name (DN) of the console authentication object —
    uni/userext/authrealm/consoleauth. This is the primary reference for this
    module; the object is a fabric-wide singleton, so the DN is fixed and does not
    vary by call.
  EOT
  value       = aci_console_authentication.this.id
}

output "realm" {
  description = "The configured console authentication realm (aaaConsoleAuth.realm), if set."
  value       = aci_console_authentication.this.realm
}

output "default_authentication_id" {
  description = "DN of the default authentication object (uni/userext/authrealm/defaultauth), if managed; null otherwise."
  value       = try(aci_default_authentication.this["default"].id, null)
}

output "authentication_properties_id" {
  description = "DN of the authentication properties object (uni/userext/authrealm), if managed; null otherwise."
  value       = try(aci_authentication_properties.this["default"].id, null)
}

output "global_security_id" {
  description = "DN of the global security object (uni/userext), if managed; null otherwise."
  value       = try(aci_global_security.this["default"].id, null)
}
