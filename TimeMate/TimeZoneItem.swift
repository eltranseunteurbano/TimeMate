import Foundation

struct TimeZoneItem: Identifiable, Equatable {
    let id = UUID()
    let name: String
    let timeZone: TimeZone
    let flag: String

    init(name: String, timeZone: TimeZone) {
        self.name = name
        self.timeZone = timeZone
        self.flag = TimeZoneItem.countryFlag(for: timeZone.identifier)
    }

    // Bandera derivada del código ISO del país (ver TimeZoneCountry) — cubre
    // cualquier zona horaria, no solo una lista fija de ciudades.
    static func countryFlag(for timeZoneIdentifier: String) -> String {
        TimeZoneCountry.flagEmoji(for: timeZoneIdentifier) ?? "🌐"
    }
}

// Persistencia en UserDefaults (nombre + identifier; id/flag se recalculan al decodificar)
extension TimeZoneItem: Codable {
    private enum CodingKeys: String, CodingKey { case name, identifier }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let name = try c.decode(String.self, forKey: .name)
        let identifier = try c.decode(String.self, forKey: .identifier)
        self.init(name: name, timeZone: TimeZone(identifier: identifier) ?? .current)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(name, forKey: .name)
        try c.encode(timeZone.identifier, forKey: .identifier)
    }

    private static let storageKey = "savedTimeZones"

    static func loadSaved() -> [TimeZoneItem] {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let items = try? JSONDecoder().decode([TimeZoneItem].self, from: data) else { return [] }
        return items
    }

    static func persist(_ items: [TimeZoneItem]) {
        guard let data = try? JSONEncoder().encode(items) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }
}
