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
    
    // Helper para obtener bandera (Static para ser usado por el DataSource también)
    static func countryFlag(for timeZoneIdentifier: String) -> String {
        let id = timeZoneIdentifier
        
        // South America & Mexico
        if id.contains("Bogota") || id.contains("Colombia") { return "🇨🇴" }
        if id.contains("Sao_Paulo") || id.contains("Brazil") || id.contains("Rio_Branco") { return "🇧🇷" }
        if id.contains("Mexico") { return "🇲🇽" }
        if id.contains("Buenos_Aires") || id.contains("Argentina") { return "🇦🇷" }
        if id.contains("Santiago") || id.contains("Chile") { return "🇨🇱" }
        if id.contains("Lima") || id.contains("Peru") { return "🇵🇪" }
        if id.contains("Caracas") || id.contains("Venezuela") { return "🇻🇪" }
        
        // USA & North America specific (Evitar "America" genérico para USA)
        if id.contains("New_York") || id.contains("Los_Angeles") || id.contains("Chicago") || id.contains("Detroit") || id.contains("Denver") || id.contains("Phoenix") || id.contains("Anchorage") || id.contains("Honolulu") || id.contains("Indianapolis") || id.contains("Atlanta") || id.contains("San_Francisco") { return "🇺🇸" }
        if id.contains("Vancouver") || id.contains("Toronto") || id.contains("Edmonton") || id.contains("Winnipeg") || id.contains("Montreal") { return "🇨🇦" }
        
        // Europe
        if id.contains("Madrid") || id.contains("Spain") || id.contains("Ceuta") || id.contains("Canary") { return "🇪🇸" }
        if id.contains("London") || id.contains("UK") { return "🇬🇧" }
        if id.contains("Paris") { return "🇫🇷" }
        if id.contains("Berlin") { return "🇩🇪" }
        if id.contains("Rome") { return "🇮🇹" }
        if id.contains("Moscow") { return "🇷🇺" }
        if id.contains("Amsterdam") { return "🇳🇱" }
        if id.contains("Zurich") { return "🇨🇭" }
        if id.contains("Lisbon") || id.contains("Portugal") { return "🇵🇹" }
        if id.contains("Athens") { return "🇬🇷" }
        
        // Asia / Oceania
        if id.contains("Tokyo") { return "🇯🇵" }
        if id.contains("Sydney") || id.contains("Melbourne") || id.contains("Perth") { return "🇦🇺" }
        if id.contains("Shanghai") || id.contains("Beijing") { return "🇨🇳" }
        if id.contains("Seoul") { return "🇰🇷" }
        if id.contains("Dubai") { return "🇦🇪" }
        if id.contains("Singapore") { return "🇸🇬" }
        if id.contains("Honk_Kong") { return "🇭🇰" }
        if id.contains("Bangkok") { return "🇹🇭" }
        
        return "🌐"
    }
}
