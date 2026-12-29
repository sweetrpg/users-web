import Vapor

/// auth-api `GET /authz/me`.
struct CallerRoles: Decodable, Equatable {
  let sub: String
  let roles: [String]
  let denied: Bool
}

/// One entry of entitlements-api `GET /me/entitlements`: `value` is a bool for a flag and a
/// number for a limit. The response carries no source or override information.
struct CallerEntitlement: Decodable, Equatable {
  let key: String
  let type: String
  let value: EntitlementValue
  let description: String?
}

enum EntitlementValue: Decodable, Equatable {
  case flag(Bool)
  case limit(Int)
  /// Any other value (a fractional number, a string, null): shown as text so one odd key does
  /// not fail the whole list.
  case text(String)

  init(from decoder: Decoder) throws {
    let container = try decoder.singleValueContainer()
    if let flag = try? container.decode(Bool.self) {
      self = .flag(flag)
    } else if let number = try? container.decode(Int.self) {
      self = .limit(number)
    } else if let number = try? container.decode(Double.self) {
      self = .text(String(number))
    } else if let text = try? container.decode(String.self) {
      self = .text(text)
    } else {
      self = .text("")
    }
  }
}

struct CallerEntitlementsResponse: Decodable {
  let entitlements: [CallerEntitlement]
}

protocol RolesReading: Sendable {
  func roles(accessToken: String) async throws -> CallerRoles
}

protocol EntitlementsReading: Sendable {
  func entitlements(accessToken: String) async throws -> [CallerEntitlement]
}

/// Both calls forward the session bearer and nothing else, with a short timeout so a slow
/// service cannot hold the profile page.
private let accessCallTimeoutSeconds: Int64 = 2

private func getJSON<T: Decodable>(
  _ client: Client, url: String, accessToken: String, as type: T.Type
) async throws -> T {
  let response = try await client.get(URI(string: url)) { req in
    req.headers.bearerAuthorization = BearerAuthorization(token: accessToken)
    req.timeout = .seconds(accessCallTimeoutSeconds)
  }
  guard (200..<300).contains(response.status.code) else {
    throw Abort(response.status, reason: "request failed with status \(response.status.code)")
  }
  return try response.content.decode(T.self)
}

struct AuthAPIRolesReader: RolesReading {
  let client: Client
  let baseURL: String

  func roles(accessToken: String) async throws -> CallerRoles {
    try await getJSON(
      client, url: baseURL + "/authz/me", accessToken: accessToken, as: CallerRoles.self)
  }
}

struct EntitlementsAPIReader: EntitlementsReading {
  let client: Client
  let baseURL: String

  func entitlements(accessToken: String) async throws -> [CallerEntitlement] {
    try await getJSON(
      client, url: baseURL + "/me/entitlements", accessToken: accessToken,
      as: CallerEntitlementsResponse.self
    ).entitlements
  }
}

extension Application {
  private struct AccessReadersKey: StorageKey {
    typealias Value = (roles: any RolesReading, entitlements: any EntitlementsReading)
  }

  /// Test seam: replaces both HTTP readers.
  func useAccessReaders(roles: any RolesReading, entitlements: any EntitlementsReading) {
    storage[AccessReadersKey.self] = (roles, entitlements)
  }

  fileprivate var accessReaderOverride:
    (roles: any RolesReading, entitlements: any EntitlementsReading)?
  {
    storage[AccessReadersKey.self]
  }
}

extension Request {
  var rolesReader: any RolesReading {
    application.accessReaderOverride?.roles
      ?? AuthAPIRolesReader(client: client, baseURL: accessConfig.authAPIURL)
  }

  var entitlementsReader: any EntitlementsReading {
    application.accessReaderOverride?.entitlements
      ?? EntitlementsAPIReader(client: client, baseURL: accessConfig.entitlementsAPIURL)
  }
}
