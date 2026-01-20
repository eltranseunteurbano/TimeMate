import Foundation

struct TimeZoneItem: Identifiable {
    let id = UUID()
    let name: String
    let timeZone: TimeZone
}
