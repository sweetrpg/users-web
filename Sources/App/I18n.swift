import NIOConcurrencyHelpers
import Vapor

class I18n {
  /// Locked because tests run `configure` in parallel, and each run stores the table again.
  private static let tables = NIOLockedValueBox<[String: [String: String]]>([:])

  static func loadTables() throws {
    let decoder = JSONDecoder()
    let paths = [
      "Resources/Localizations/en.json",
      "frontends/users-web/Resources/Localizations/en.json",
    ]

    for path in paths {
      if let enData = try? String(contentsOfFile: path, encoding: .utf8).data(using: .utf8) {
        let enTable = try? decoder.decode([String: String].self, from: enData)
        if let table = enTable {
          tables.withLockedValue { $0["en"] = table }
          return
        }
      }
    }
  }

  static func table(for locale: String) -> [String: String] {
    tables.withLockedValue { $0[locale] ?? $0["en"] ?? [:] }
  }
}

extension Request {
  var l10n: [String: String] {
    I18n.table(for: "en")
  }
}
