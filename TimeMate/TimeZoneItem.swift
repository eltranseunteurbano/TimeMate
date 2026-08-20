import Foundation

struct TimeZoneItem: Identifiable {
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
