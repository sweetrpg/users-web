import Foundation
import NIOConcurrencyHelpers
import Testing
import VaporTesting

@testable import App

private struct FakeRoles: RolesReading {
  let result: Result<CallerRoles, any Error>
  func roles(accessToken: String) async throws -> CallerRoles { try result.get() }
}

private struct FakeEntitlements: EntitlementsReading {
  let result: Result<[CallerEntitlement], any Error>
  func entitlements(accessToken: String) async throws -> [CallerEntitlement] { try result.get() }
}

private struct Down: Error {}

private let sampleUser = LeafUser(
  SessionUser(
    sub: "auth0|abc", name: "Ada", email: "ada@example.com", roles: [], accessToken: "tok",
    expiry: Date().addingTimeInterval(3600)))

private func renderAccess(roles: FakeRoles, entitlements: FakeEntitlements) async throws -> String {
  var html = ""
  try await withApp { app in
    try I18n.loadTables()
    app.views.use(.leaf)
    app.get("test-access") { req async throws -> View in
      let access = await AccessView.load(
        accessToken: "tok", roles: roles, entitlements: entitlements, logger: req.logger)
      return try await req.view.render(
        "profile",
        ProfileView(
          req: req, user: sampleUser,
          profile: Profile(
            name: "Ada", email: "ada@example.com", bio: "", website: "", termsAccepted: nil),
          access: access))
    }
    try await app.testing().test(.GET, "test-access") { res in
      #expect(res.status == .ok)
      html = res.body.string
    }
  }
  return html
}

private let userRoles = CallerRoles(sub: "auth0|abc", roles: ["user", "admin"], denied: false)
private let sampleEntitlements = [
  CallerEntitlement(key: "feature.beta", type: "flag", value: .flag(true), description: "Beta"),
  CallerEntitlement(key: "feature.off", type: "flag", value: .flag(false), description: nil),
  CallerEntitlement(key: "limit.shelves", type: "limit", value: .limit(7), description: "Shelves"),
]

// Extends LeafTemplateTests so these Leaf renders share its .serialized ordering.
extension LeafTemplateTests {
  @Test("access section lists roles, flags as on or off, and limits as numbers")
  func accessBothSucceed() async throws {
    let html = try await renderAccess(
      roles: FakeRoles(result: .success(userRoles)),
      entitlements: FakeEntitlements(result: .success(sampleEntitlements)))
    #expect(html.contains("<li>admin</li>"))
    #expect(html.contains("<span>Beta</span>"))
    #expect(html.contains("On</strong>"))
    #expect(html.contains("<span>feature.off</span>"))
    #expect(html.contains("Off</strong>"))
    #expect(html.contains("<strong>7</strong>"))
    #expect(!html.contains("Could not load"))
  }

  @Test("a failing entitlements call leaves the roles and the form, with its own notice")
  func accessEntitlementsFail() async throws {
    let html = try await renderAccess(
      roles: FakeRoles(result: .success(userRoles)),
      entitlements: FakeEntitlements(result: .failure(Down())))
    #expect(html.contains("Could not load entitlements right now"))
    #expect(!html.contains("Could not load roles right now"))
    #expect(html.contains("<li>admin</li>"))
    #expect(html.contains("data-testid=\"profile-terms\""))
  }

  @Test("a failing roles call leaves the entitlements and the form, with its own notice")
  func accessRolesFail() async throws {
    let html = try await renderAccess(
      roles: FakeRoles(result: .failure(Down())),
      entitlements: FakeEntitlements(result: .success(sampleEntitlements)))
    #expect(html.contains("Could not load roles right now"))
    #expect(!html.contains("Could not load entitlements right now"))
    #expect(html.contains("<span>Beta</span>"))
    #expect(html.contains("data-testid=\"profile-terms\""))
  }

  @Test("a denied account is called restricted and still lists its roles")
  func accessDenied() async throws {
    let html = try await renderAccess(
      roles: FakeRoles(
        result: .success(CallerRoles(sub: "auth0|abc", roles: ["user"], denied: true))),
      entitlements: FakeEntitlements(result: .success([])))
    #expect(html.contains("This account is restricted."))
    #expect(html.contains("<li>user</li>"))
  }

  @Test("hostile role and entitlement text is escaped")
  func accessEscapesMarkup() async throws {
    let html = try await renderAccess(
      roles: FakeRoles(
        result: .success(CallerRoles(sub: "s", roles: ["<script>alert(1)</script>"], denied: false))
      ),
      entitlements: FakeEntitlements(
        result: .success([
          CallerEntitlement(
            key: "k", type: "flag", value: .flag(true), description: "<img src=x onerror=y>")
        ])))
    #expect(!html.contains("<script>alert(1)"))
    #expect(!html.contains("<img src=x"))
    #expect(html.contains("&lt;script&gt;alert(1)"))
    #expect(html.contains("&lt;img src=x"))
  }
}

private func jsonReply(_ body: String) -> Response {
  Response(
    status: .ok, headers: ["content-type": "application/json"], body: .init(string: body))
}

@Suite("Access clients")
struct AccessClientTests {
  @Test("fractional, string and null values decode as text instead of failing the list")
  func oddValuesDecodeAsText() throws {
    let json = Data(
      #"{"entitlements":[{"key":"a","type":"limit","value":2.5},{"key":"b","type":"limit","value":"many"},{"key":"c","type":"limit","value":null},{"key":"d","type":"flag","value":true}]}"#
        .utf8)
    let decoded = try JSONDecoder().decode(CallerEntitlementsResponse.self, from: json)
    #expect(
      decoded.entitlements.map(\.value) == [.text("2.5"), .text("many"), .text(""), .flag(true)])
  }

  @Test("both readers forward only the user's bearer and decode flag and limit values")
  func readersForwardTheUsersBearer() async throws {
    let seen = NIOLockedValueBox<[String]>([])
    let app = try await Application.make(Environment(name: "testing", arguments: ["vapor"]))
    app.http.server.configuration.hostname = "127.0.0.1"
    app.http.server.configuration.port = 0
    app.get("authz", "me") { req -> Response in
      seen.withLockedValue {
        $0.append("roles \(req.headers.first(name: .authorization) ?? "none")")
      }
      return jsonReply(#"{"sub":"auth0|abc","roles":["user"],"denied":false}"#)
    }
    app.get("me", "entitlements") { req -> Response in
      seen.withLockedValue {
        $0.append("ents \(req.headers.first(name: .authorization) ?? "none")")
      }
      return jsonReply(
        #"{"entitlements":[{"key":"a","type":"flag","value":true},{"key":"b","type":"limit","value":3,"description":"B"}]}"#
      )
    }
    try await app.startup()
    let port = try #require(app.http.server.shared.localAddress?.port)
    let base = "http://127.0.0.1:\(port)"

    let roles = try await AuthAPIRolesReader(client: app.client, baseURL: base)
      .roles(accessToken: "user-token")
    let entitlements = try await EntitlementsAPIReader(client: app.client, baseURL: base)
      .entitlements(accessToken: "user-token")
    try await app.asyncShutdown()

    #expect(roles == CallerRoles(sub: "auth0|abc", roles: ["user"], denied: false))
    #expect(entitlements.map(\.value) == [.flag(true), .limit(3)])
    #expect(seen.withLockedValue { $0 } == ["roles Bearer user-token", "ents Bearer user-token"])
  }

  @Test("a non-2xx reply makes the reader throw so the list fails open")
  func nonSuccessThrows() async throws {
    let app = try await Application.make(Environment(name: "testing", arguments: ["vapor"]))
    app.http.server.configuration.hostname = "127.0.0.1"
    app.http.server.configuration.port = 0
    app.get("authz", "me") { _ -> Response in Response(status: .unauthorized) }
    try await app.startup()
    let port = try #require(app.http.server.shared.localAddress?.port)
    let reader = AuthAPIRolesReader(client: app.client, baseURL: "http://127.0.0.1:\(port)")
    var threw = false
    do { _ = try await reader.roles(accessToken: "t") } catch { threw = true }
    try await app.asyncShutdown()
    #expect(threw)
  }
}
