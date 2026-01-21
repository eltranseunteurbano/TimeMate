import SwiftUI

// Cache para DateFormatters
struct DateFormatterCache {
    static let hourMinute24: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "HH:mm"; return f
    }()
    static let hourMinute12: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "hh:mm"; return f
    }()
    static let seconds: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "ss"; return f
    }()
    static let amPm: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "a"; return f
    }()
    static let date: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "EEEE, d MMMM yyyy"
        f.locale = Locale(identifier: "es_ES"); return f
    }()
}

// Actor para manejar la búsqueda de zonas horarias en background con cache y optimización
// Actor para manejar la búsqueda de zonas horarias en background con cache y optimización
actor TimeZoneDataSource {
    struct SearchableTimeZone: Identifiable, Hashable {
        let id = UUID()
        let identifier: String
        let displayName: String
        let region: String
        let flag: String
        let searchString: String // Búsqueda pre-lowercased
    }
    
    // Cache de resultados de búsqueda
    private var searchCache: [String: [SearchableTimeZone]] = [:]
    
    private var allTimeZones: [SearchableTimeZone] = []
    private var commonTimeZones: [SearchableTimeZone] = []
    
    // Lista de las 50 ciudades más comunes
    private let commonIdentifiers: Set<String> = [
        "America/New_York", "Europe/London", "Asia/Tokyo", "America/Los_Angeles", "Europe/Paris",
        "Europe/Madrid", "America/Sao_Paulo", "Asia/Dubai", "Asia/Hong_Kong", "Asia/Singapore",
        "Australia/Sydney", "Europe/Berlin", "Europe/Rome", "America/Chicago", "America/Toronto",
        "Europe/Moscow", "Asia/Shanghai", "Asia/Seoul", "America/Mexico_City", "America/Bogota",
        "America/Buenos_Aires", "Europe/Amsterdam", "Europe/Brussels", "Europe/Zurich", "Europe/Vienna",
        "Asia/Bangkok", "Asia/Jakarta", "Asia/Mumbai", "Pacific/Auckland", "America/Vancouver",
        "Africa/Cairo", "Africa/Johannesburg", "America/Lima", "America/Santiago", "Asia/Taipei",
        "Asia/Kuala_Lumpur", "America/Phoenix", "America/Denver", "America/Detroit", "Europe/Stockholm",
        "Europe/Oslo", "Europe/Copenhagen", "Europe/Dublin", "Europe/Lisbon", "Europe/Athens",
        "Europe/Istanbul", "Asia/Jerusalem", "Pacific/Honolulu", "America/Anchorage"
    ]
    
    init() {
        let identifiers = TimeZone.knownTimeZoneIdentifiers
        var all: [SearchableTimeZone] = []
        var common: [SearchableTimeZone] = []
        
        for id in identifiers {
            let components = id.split(separator: "/")
            let region = components.first.map(String.init) ?? "Other"
            let city = components.last?.replacingOccurrences(of: "_", with: " ") ?? id
            let flag = TimeZoneItem.countryFlag(for: id)
            
            let item = SearchableTimeZone(
                identifier: id,
                displayName: city,
                region: region,
                flag: flag,
                searchString: (id + " " + city).lowercased()
            )
            
            all.append(item)
            if commonIdentifiers.contains(id) {
                common.append(item)
            }
        }
        
        self.allTimeZones = all
        self.commonTimeZones = common
    }
    
    func search(query: String) -> [SearchableTimeZone] {
        // 0. Revisar Cache
        let lowerQuery = query.lowercased()
        if let cached = searchCache[lowerQuery] {
            return cached
        }
        
        // 1. Si está vacío, devolver comunes
        if query.isEmpty {
            return commonTimeZones
        }
        
        // 2. Buscar primero en comunes (rápido)
        let commonMatches = commonTimeZones.filter { $0.searchString.contains(lowerQuery) }
        
        // 3. Resultado rápido
        if !commonMatches.isEmpty || query.count < 3 {
            searchCache[lowerQuery] = commonMatches
            return commonMatches
        }
        
        // 4. Búsqueda Full
        let allMatches = allTimeZones.filter { $0.searchString.contains(lowerQuery) }
        searchCache[lowerQuery] = allMatches
        return allMatches
    }
}

// Wrapper principal
struct TimeMateAppView: View {
    @State private var showSplash = true
    var body: some View {
        ZStack {
            if showSplash {
                SplashScreen().transition(.opacity)
            } else {
                ContentView().transition(.opacity)
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                withAnimation(.easeOut(duration: 0.5)) { showSplash = false }
            }
        }
    }
}

// Splash Screen
struct SplashScreen: View {
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 20) {
                Image(systemName: "clock.fill").font(.system(size: 80)).foregroundColor(.blue)
                Text("TimeMate").font(.system(size: 40, weight: .bold, design: .monospaced)).foregroundColor(.white)
                Text("v1.0").font(.system(size: 16, weight: .medium, design: .monospaced)).foregroundColor(.gray)
            }
        }
    }
}

struct ContentView: View {
    @State private var is24HourFormat = true
    @State private var showSettings = false
    
    @State private var timeZones: [TimeZoneItem] = [
        TimeZoneItem(name: "São Paulo", timeZone: TimeZone(identifier: "America/Sao_Paulo") ?? TimeZone.current),
        TimeZoneItem(name: "Tampa", timeZone: TimeZone(identifier: "America/New_York") ?? TimeZone.current),
        TimeZoneItem(name: "Madrid", timeZone: TimeZone(identifier: "Europe/Madrid") ?? TimeZone.current)
    ]
    
    @State private var isIdle = false
    @State private var lastInteractionTime = Date()
    // dataSource compartido para el picker
    @StateObject private var tzDataSource = TimeZoneDataSourceWrapper()
    
    var body: some View {
        // TimelineView para renderizado eficiente
        TimelineView(.periodic(from: .now, by: 1.0)) { context in
            let currentTime = context.date
            
            ZStack {
                Color.black.ignoresSafeArea()
                
                // Gestos
                Color.white.opacity(0.001)
                    .onTapGesture { resetInactivityTimer() }
                    .onTapGesture(count: 2) {
                        if isIdle { resetInactivityTimer() }
                        else { withAnimation { isIdle = true } }
                    }
                
                VStack(spacing: 0) {
                    // Header
                    headerView
                        .opacity(isIdle ? 0 : 1)
                        .animation(.easeInOut(duration: 0.5), value: isIdle)
                    
                    Spacer()
                    
                    // Reloj Principal
                    mainClockView(currentTime: currentTime)
                        .opacity(isIdle ? 0.5 : 1)
                        .animation(.easeInOut(duration: 0.5), value: isIdle)
                        .animation(.spring(response: 0.6, dampingFraction: 0.8), value: is24HourFormat)
                    
                    Spacer()
                    
                    // Relojes Secundarios
                    if !timeZones.isEmpty {
                        secondaryClocksView(currentTime: currentTime)
                            .padding(.bottom, 50)
                            .opacity(isIdle ? 0.3 : 1)
                            .animation(.easeInOut(duration: 0.5), value: isIdle)
                            .animation(.spring(response: 0.6, dampingFraction: 0.8), value: is24HourFormat)
                    }
                }
            }
            .onChange(of: currentTime) { _ in checkInactivity() }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView(timeZones: $timeZones, dataSource: tzDataSource)
        }
    }
    
    var headerView: some View {
        HStack {
            Button(action: {
                resetInactivityTimer()
                showSettings = true
            }) {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 24))
                    .foregroundColor(.white)
            }
            .padding(.leading, 30)
            
            Spacer()
            
            HStack(spacing: 12) {
                Text("24h")
                    .font(.system(size: 16, weight: .medium, design: .monospaced))
                    .foregroundColor(is24HourFormat ? .white : .gray)
                
                Toggle("", isOn: $is24HourFormat)
                    .labelsHidden()
                    .tint(.blue)
                    .onChange(of: is24HourFormat) { _ in resetInactivityTimer() }
                
                Text("AM/PM")
                    .font(.system(size: 16, weight: .medium, design: .monospaced))
                    .foregroundColor(!is24HourFormat ? .white : .gray)
            }
            .padding(.trailing, 30)
        }
        .padding(.top, 20)
    }
    
    func mainClockView(currentTime: Date) -> some View {
        VStack(spacing: 15) {
            HStack(spacing: 0) {
                Text(hourMinuteString(for: currentTime, in: .current))
                    .contentTransition(.numericText())
                    .font(.system(size: 150, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)
                    .id("main" + (is24HourFormat ? "24" : "12"))
                
                Text(":")
                    .font(.system(size: 150, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)
                    .opacity(0.5)
                
                Text(secondsString(for: currentTime))
                    .contentTransition(.numericText())
                    .font(.system(size: 150, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)
                    .opacity(0.5)
            }
            
            if !is24HourFormat {
                Text(amPmString(for: currentTime, in: .current))
                    .font(.system(size: 40, weight: .semibold, design: .monospaced))
                    .foregroundColor(.gray)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            
            HStack {
                Text(TimeZoneItem.countryFlag(for: TimeZone.current.identifier)).font(.system(size: 30))
                Text(dateString(for: currentTime))
                    .font(.system(size: 28, weight: .medium, design: .monospaced))
                    .foregroundColor(.gray)
            }
            .padding(.top, 10)
            
            // Ciudad y Pais actual
            Text(formattedCurrentLocation())
                .font(.system(size: 20, weight: .medium, design: .monospaced))
                .foregroundColor(.gray.opacity(0.8))
        }
    }
    
    func secondaryClocksView(currentTime: Date) -> some View {
        HStack(spacing: 50) {
            ForEach(timeZones) { zone in
                VStack(spacing: 8) {
                    HStack(spacing: 8) {
                        Text(zone.flag).font(.system(size: 24))
                        Text(zone.name)
                            .font(.system(size: 20, weight: .medium, design: .monospaced))
                            .foregroundColor(.gray)
                    }
                    
                    HStack(spacing: 0) {
                        Text(hourMinuteString(for: currentTime, in: zone.timeZone))
                            .contentTransition(.numericText())
                            .font(.system(size: 40, weight: .semibold, design: .monospaced))
                            .foregroundColor(.white)
                            .id("sub" + zone.id.uuidString + (is24HourFormat ? "24" : "12"))
                        
                        Text(":")
                            .font(.system(size: 40, weight: .semibold, design: .monospaced))
                            .foregroundColor(.white)
                            .opacity(0.5)
                        
                        Text(secondsString(for: currentTime))
                            .contentTransition(.numericText())
                            .font(.system(size: 40, weight: .semibold, design: .monospaced))
                            .foregroundColor(.white)
                            .opacity(0.5)
                    }
                    
                    if !is24HourFormat {
                        Text(amPmString(for: currentTime, in: zone.timeZone))
                            .font(.system(size: 16, weight: .medium, design: .monospaced))
                            .foregroundColor(.gray)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
            }
        }
    }
    
    func resetInactivityTimer() {
        lastInteractionTime = Date()
        withAnimation { isIdle = false }
    }
    
    func checkInactivity() {
        if !isIdle && Date().timeIntervalSince(lastInteractionTime) > 5 {
            withAnimation { isIdle = true }
        }
    }
    
    // Helpers
    func hourMinuteString(for date: Date, in timeZone: TimeZone) -> String {
        let f = is24HourFormat ? DateFormatterCache.hourMinute24 : DateFormatterCache.hourMinute12
        f.timeZone = timeZone
        return f.string(from: date)
    }
    func secondsString(for date: Date) -> String { DateFormatterCache.seconds.string(from: date) }
    func amPmString(for date: Date, in timeZone: TimeZone) -> String {
        let f = DateFormatterCache.amPm; f.timeZone = timeZone; return f.string(from: date)
    }
    func dateString(for date: Date) -> String { DateFormatterCache.date.string(from: date) }
    
    func formattedCurrentLocation() -> String {
        let id = TimeZone.current.identifier
        let components = id.split(separator: "/")
        if components.count >= 2 {
            let city = components.last?.replacingOccurrences(of: "_", with: " ") ?? ""
            let region = components.first ?? ""
            return "\(city), \(region)"
        }
        return id
    }
}

// Wrapper para inyectar el actor en la vista
class TimeZoneDataSourceWrapper: ObservableObject {
    let actor = TimeZoneDataSource()
}

// Vista de configuración
struct SettingsView: View {
    @Environment(\.dismiss) var dismiss
    @Binding var timeZones: [TimeZoneItem]
    var dataSource: TimeZoneDataSourceWrapper
    @State private var searchText = ""
    
    var body: some View {
        NavigationView {
            List {
                Section(header: Text("Zonas Horarias Activas")) {
                    if timeZones.isEmpty {
                        Text("No agregadas").foregroundColor(.gray)
                    } else {
                        ForEach(timeZones) { zone in
                            HStack {
                                Text(zone.name)
                                Spacer()
                                Text(zone.timeZone.identifier).font(.caption).foregroundColor(.gray)
                            }
                        }
                        .onDelete { timeZones.remove(atOffsets: $0) }
                    }
                }
                
                Section(header: Text("Agregar Zona Horaria")) {
                    NavigationLink(destination: TimeZonePickerView(timeZones: $timeZones, dataSource: dataSource.actor)) {
                        HStack {
                            Image(systemName: "plus.circle.fill").foregroundColor(.blue)
                            Text("Agregar nueva zona horaria")
                        }
                    }
                    .disabled(timeZones.count >= 3)
                }
            }
            .navigationTitle("Configuración")
            .toolbar { Button("Listo") { dismiss() } }
        }
    }
}

// Selector Optimizado con Debounce y Lista Plana
struct TimeZonePickerView: View {
    @Environment(\.dismiss) var dismiss
    @Binding var timeZones: [TimeZoneItem]
    var dataSource: TimeZoneDataSource
    
    @State private var searchText = ""
    @State private var searchResults: [TimeZoneDataSource.SearchableTimeZone] = []
    @State private var isSearching = false // Estado de carga
    
    var body: some View {
        List {
            if isSearching {
                HStack {
                    Spacer()
                    ProgressView("Buscando...")
                    Spacer()
                }
                .listRowBackground(Color.clear)
            } else if searchResults.isEmpty && !searchText.isEmpty {
                Text("No se encontraron resultados")
                    .foregroundColor(.gray)
            }
            
            // Renderizado PLANA para máximo performance
            ForEach(searchResults) { item in
                Button(action: {
                    addTimeZone(from: item)
                }) {
                    HStack {
                        // Bandera (Pre-calculada en Actor, lectura directa O(1))
                        Text(item.flag)
                            .font(.title2)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.displayName)
                                .foregroundColor(.primary)
                                .font(.body)
                            
                            Text(item.region)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .listStyle(.plain) // Estilo plano es mas rapido que InsetGrouped para listas largas
        .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always))
        .task(id: searchText) {
            isSearching = true
            // Debounce: Sleep cancelable
            try? await Task.sleep(nanoseconds: 300_000_000)
            
            // Búsqueda en actor retorna array plano
            let results = await dataSource.search(query: searchText)
            
            await MainActor.run {
                self.searchResults = results
                self.isSearching = false
            }
        }
        .task {
            // Carga inicial (Top 50)
            let initial = await dataSource.search(query: "")
            await MainActor.run {
                self.searchResults = initial
            }
        }
    }
    
    func addTimeZone(from item: TimeZoneDataSource.SearchableTimeZone) {
        if let tz = TimeZone(identifier: item.identifier), !timeZones.contains(where: { $0.timeZone.identifier == item.identifier }) {
            timeZones.append(TimeZoneItem(name: item.displayName, timeZone: tz))
            dismiss()
        }
    }
}
