import Vapor

/// Base URLs for the two services the profile's Access section reads. Both are called with the
/// signed-in user's own bearer (PADR-0037); this app holds no service credential for either.
struct AccessConfig {
  let authAPIURL: String
  let entitlementsAPIURL: String
}

extension Request {
  var accessConfig: AccessConfig {
    AccessConfig(
      authAPIURL: Environment.get("AUTH_API_URL")
        ?? "http://api-v1.sweetrpg-auth.svc.cluster.local:8000",
      entitlementsAPIURL: Environment.get("ENTITLEMENTS_API_URL")
        ?? "http://api-v1.sweetrpg-entitlements.svc.cluster.local:8000")
  }
}
