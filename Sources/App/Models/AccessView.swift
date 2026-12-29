import Vapor

/// Render context for the profile's Access section. Each list loads on its own: a failure sets
/// that list's `...Failed` flag and leaves the other list and the rest of the page alone.
struct AccessView: Encodable {
  struct Row: Encodable {
    let label: String
    let isFlag: Bool
    let isOn: Bool
    let value: String
  }

  let roles: [String]
  let rolesFailed: Bool
  let denied: Bool
  let entitlements: [Row]
  let entitlementsFailed: Bool
  let hasRoles: Bool
  let hasEntitlements: Bool

  init(roles: CallerRoles?, entitlements: [CallerEntitlement]?) {
    self.roles = roles?.roles ?? []
    self.rolesFailed = roles == nil
    self.denied = roles?.denied ?? false
    self.entitlements = (entitlements ?? []).map(Self.row)
    self.entitlementsFailed = entitlements == nil
    self.hasRoles = !(roles?.roles.isEmpty ?? true)
    self.hasEntitlements = !(entitlements?.isEmpty ?? true)
  }

  private static func row(_ entitlement: CallerEntitlement) -> Row {
    let label = entitlement.description.flatMap { $0.isEmpty ? nil : $0 } ?? entitlement.key
    switch entitlement.value {
    case .flag(let on): return Row(label: label, isFlag: true, isOn: on, value: "")
    case .text(let text): return Row(label: label, isFlag: false, isOn: false, value: text)
    case .limit(let number):
      return Row(label: label, isFlag: false, isOn: false, value: String(number))
    }
  }

  /// Reads both lists concurrently. A thrown error is logged and becomes a failed list.
  static func load(
    accessToken: String, roles: any RolesReading, entitlements: any EntitlementsReading,
    logger: Logger
  ) async -> AccessView {
    async let rolesResult = attempt("roles", logger) {
      try await roles.roles(accessToken: accessToken)
    }
    async let entitlementsResult = attempt("entitlements", logger) {
      try await entitlements.entitlements(accessToken: accessToken)
    }
    return AccessView(roles: await rolesResult, entitlements: await entitlementsResult)
  }

  private static func attempt<T>(
    _ name: String, _ logger: Logger, _ call: () async throws -> T
  ) async -> T? {
    do {
      return try await call()
    } catch {
      logger.warning("could not load \(name) for the profile Access section: \(error)")
      return nil
    }
  }
}
