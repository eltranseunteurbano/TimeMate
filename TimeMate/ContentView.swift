import SwiftUI

struct ContentView: View {
    @StateObject private var locationManager = LocationManager()
    @State private var timeZones: [TimeZoneItem] = [
        TimeZoneItem(name: "New York", timeZone: TimeZone(identifier: "America/New_York")!),
        TimeZoneItem(name: "London", timeZone: TimeZone(identifier: "Europe/London")!)
    ]
    
    var body: some View {
        VStack {
            Text("Diferencia Horaria")
                .font(.headline)
                .padding(.bottom, 5)
            
            if let currentTimeZone = locationManager.currentTimeZone {
                ForEach(timeZones) { zone in
                    let difference = timeDifference(from: currentTimeZone, to: zone.timeZone)
                    Text("\(zone.name): \(difference) horas de diferencia")
                }
            } else {
                Text("Obteniendo ubicación...")
            }
        }
        .frame(width: 300, height: 150)
        .padding()
    }
    
    // Función para calcular la diferencia horaria
    func timeDifference(from: TimeZone, to: TimeZone) -> Int {
        let currentTimeOffset = from.secondsFromGMT() / 3600
        let targetTimeOffset = to.secondsFromGMT() / 3600
        return targetTimeOffset - currentTimeOffset
    }
}
