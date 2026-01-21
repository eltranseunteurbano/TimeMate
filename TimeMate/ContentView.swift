import SwiftUI

// Cache para DateFormatters para mejorar rendimiento
struct DateFormatterCache {
    static let hourMinute24: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter
    }()
    
    static let hourMinute12: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "hh:mm"
        return formatter
    }()
    
    static let seconds: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "ss"
        return formatter
    }()
    
    static let amPm: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "a"
        return formatter
    }()
    
    static let date: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, d MMMM yyyy"
        formatter.locale = Locale(identifier: "es_ES")
        return formatter
    }()
}

// Wrapper principal para manejar Splash Screen
struct TimeMateAppView: View {
    @State private var showSplash = true
    
    var body: some View {
        ZStack {
            if showSplash {
                SplashScreen()
                    .transition(.opacity)
            } else {
                ContentView()
                    .transition(.opacity)
            }
        }
        .onAppear {
            // Mostrar splash por 2 segundos
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                withAnimation(.easeOut(duration: 0.5)) {
                    showSplash = false
                }
            }
        }
    }
}

// Vista de Splash Screen
struct SplashScreen: View {
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 20) {
                Image(systemName: "clock.fill") // Placeholder hasta usar el icono real
                    .font(.system(size: 80))
                    .foregroundColor(.blue)
                
                Text("TimeMate")
                    .font(.system(size: 40, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)
                
                Text("v1.0")
                    .font(.system(size: 16, weight: .medium, design: .monospaced))
                    .foregroundColor(.gray)
            }
        }
    }
}

struct ContentView: View {
    @State private var currentTime = Date()
    @State private var is24HourFormat = true
    @State private var showSettings = false
    
    // Zonas horarias por defecto: Brasil, Tampa (USA), Madrid
    @State private var timeZones: [TimeZoneItem] = [
        TimeZoneItem(name: "São Paulo", timeZone: TimeZone(identifier: "America/Sao_Paulo") ?? TimeZone.current),
        TimeZoneItem(name: "Tampa", timeZone: TimeZone(identifier: "America/New_York") ?? TimeZone.current),
        TimeZoneItem(name: "Madrid", timeZone: TimeZone(identifier: "Europe/Madrid") ?? TimeZone.current)
    ]
    
    // Estados para el modo reposo
    @State private var isIdle = false
    @State private var lastInteractionTime = Date()
    
    // Timer para actualizar hora y verificar inactividad
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    var body: some View {
        ZStack {
            // Fondo negro
            Color.black.ignoresSafeArea()
            
            // Detector de toques para "despertar" la app o apagar pantalla (reposo)
            Color.white.opacity(0.001) // Invisible pero interactuable
                .onTapGesture {
                    resetInactivityTimer()
                }
                .onTapGesture(count: 2) {
                    // Doble tap: Alternar entre encendido y reposo manual
                    if isIdle {
                        resetInactivityTimer() // Encender
                    } else {
                        withAnimation {
                            isIdle = true // Apagar (ir a reposo)
                        }
                    }
                }
            
            VStack(spacing: 0) {
                // Barra superior con controles (se oculta en reposo)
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
                .opacity(isIdle ? 0 : 1) // Ocultar controles completamente
                .animation(.easeInOut(duration: 0.5), value: isIdle)
                
                Spacer()
                
                // Reloj principal (50% opacidad en reposo)
                VStack(spacing: 15) {
                    HStack(spacing: 0) {
                        Text(hourMinuteString(for: currentTime, in: .current))
                            .contentTransition(.numericText()) // Animación nativa de números
                            .font(.system(size: 150, weight: .bold, design: .monospaced))
                            .foregroundColor(.white)
                            .id("mainTime" + (is24HourFormat ? "24" : "12")) // Forzar redraw con animación
                        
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
                    .animation(.spring(response: 0.6, dampingFraction: 0.8), value: is24HourFormat)
                    .animation(.default, value: currentTime) // Animación suave para el cambio de segundos
                    
                    if !is24HourFormat {
                        Text(amPmString(for: currentTime, in: .current))
                            .font(.system(size: 40, weight: .semibold, design: .monospaced))
                            .foregroundColor(.gray)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                    
                    HStack {
                        // Bandera local (basada en locale, fallback a US)
                        Text(countryFlag(for: TimeZone.current.identifier))
                            .font(.system(size: 30))
                        
                        Text(dateString(for: currentTime))
                            .font(.system(size: 28, weight: .medium, design: .monospaced))
                            .foregroundColor(.gray)
                    }
                    .padding(.top, 10)
                }
                .opacity(isIdle ? 0.5 : 1) // Opacidad reducida en reposo
                .animation(.easeInOut(duration: 0.5), value: isIdle)
                .animation(.spring(response: 0.6, dampingFraction: 0.8), value: is24HourFormat) // Animar contenedor
                
                Spacer()
                
                // Relojes secundarios (30% opacidad en reposo)
                if !timeZones.isEmpty {
                    HStack(spacing: 50) {
                        ForEach(timeZones) { zone in
                            VStack(spacing: 8) {
                                // Nombre y Bandera
                                HStack(spacing: 8) {
                                    Text(countryFlag(for: zone.timeZone.identifier))
                                        .font(.system(size: 24))
                                    
                                    Text(zone.name)
                                        .font(.system(size: 20, weight: .medium, design: .monospaced))
                                        .foregroundColor(.gray)
                                }
                                
                                HStack(spacing: 0) {
                                    Text(hourMinuteString(for: currentTime, in: zone.timeZone))
                                        .contentTransition(.numericText())
                                        .font(.system(size: 40, weight: .semibold, design: .monospaced))
                                        .foregroundColor(.white)
                                        .id("subTime" + zone.id.uuidString + (is24HourFormat ? "24" : "12"))
                                    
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
                    .padding(.bottom, 50)
                    .opacity(isIdle ? 0.3 : 1) // Opacidad muy reducida en reposo
                    .animation(.easeInOut(duration: 0.5), value: isIdle)
                    .animation(.spring(response: 0.6, dampingFraction: 0.8), value: is24HourFormat)
                }
            }
        }
        .onReceive(timer) { _ in
            currentTime = Date()
            checkInactivity()
        }
        .sheet(isPresented: $showSettings) {
            SettingsView(timeZones: $timeZones)
        }
    }
    
    // Resetear el timer de inactividad al tocar
    func resetInactivityTimer() {
        lastInteractionTime = Date()
        withAnimation {
            isIdle = false
        }
    }
    
    // Verificar si ha pasado el tiempo límite
    func checkInactivity() {
        if !isIdle && Date().timeIntervalSince(lastInteractionTime) > 5 {
            withAnimation {
                isIdle = true
            }
        }
    }
    
    // FORMATTERS OPTIMIZADOS (Reutilizan instancias)
    func hourMinuteString(for date: Date, in timeZone: TimeZone) -> String {
        let formatter = is24HourFormat ? DateFormatterCache.hourMinute24 : DateFormatterCache.hourMinute12
        formatter.timeZone = timeZone
        return formatter.string(from: date)
    }
    
    func secondsString(for date: Date) -> String {
        return DateFormatterCache.seconds.string(from: date)
    }
    
    func amPmString(for date: Date, in timeZone: TimeZone) -> String {
        let formatter = DateFormatterCache.amPm
        formatter.timeZone = timeZone
        return formatter.string(from: date)
    }
    
    func dateString(for date: Date) -> String {
        return DateFormatterCache.date.string(from: date)
    }
    
    // Helper para obtener bandera del país desde identificador de zona horaria
    func countryFlag(for timeZoneIdentifier: String) -> String {
        // Mapeo básico de zonas comunes a códigos de país
        if timeZoneIdentifier.contains("Sao_Paulo") || timeZoneIdentifier.contains("Brazil") { return "🇧🇷" }
        if timeZoneIdentifier.contains("New_York") || timeZoneIdentifier.contains("Los_Angeles") || timeZoneIdentifier.contains("America") { return "🇺🇸" } // Default America to US for simplicity
        if timeZoneIdentifier.contains("Madrid") || timeZoneIdentifier.contains("Spain") { return "🇪🇸" }
        if timeZoneIdentifier.contains("London") { return "🇬🇧" }
        if timeZoneIdentifier.contains("Tokyo") { return "🇯🇵" }
        if timeZoneIdentifier.contains("Paris") { return "🇫🇷" }
        if timeZoneIdentifier.contains("Berlin") { return "🇩🇪" }
        if timeZoneIdentifier.contains("Rome") { return "🇮🇹" }
        
        // Intento genérico de inferir (no es perfecto, pero ayuda)
        let components = timeZoneIdentifier.split(separator: "/")
        if let region = components.first {
            switch region {
            case "Europe": return "🇪🇺"
            case "Asia": return "🌏"
            case "Africa": return "🌍"
            case "Australia": return "🇦🇺"
            default: return "🌐"
            }
        }
        return "🌐"
    }
}

// Vista de configuración nativa
struct SettingsView: View {
    @Environment(\.dismiss) var dismiss
    @Binding var timeZones: [TimeZoneItem]
    @State private var searchText = ""
    
    var body: some View {
        NavigationView {
            List {
                Section(header: Text("Zonas Horarias Activas")) {
                    if timeZones.isEmpty {
                        Text("No hay zonas horarias agregadas")
                            .foregroundColor(.gray)
                    } else {
                        ForEach(timeZones) { zone in
                            HStack {
                                Text(zone.name)
                                Spacer()
                                Text(zone.timeZone.identifier)
                                    .font(.caption)
                                    .foregroundColor(.gray)
                            }
                        }
                        .onDelete(perform: deleteTimeZone)
                    }
                }
                
                Section(header: Text("Agregar Zona Horaria")) {
                    NavigationLink(destination: TimeZonePickerView(
                        timeZones: $timeZones,
                        searchText: $searchText
                    )) {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                                .foregroundColor(.blue)
                            Text("Agregar nueva zona horaria")
                        }
                    }
                    .disabled(timeZones.count >= 3)
                }
            }
            .navigationTitle("Configuración")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Listo") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    func deleteTimeZone(at offsets: IndexSet) {
        timeZones.remove(atOffsets: offsets)
    }
}

// Vista separada para el selector de zona horaria optimizado
struct TimeZonePickerView: View {
    @Environment(\.dismiss) var dismiss
    @Binding var timeZones: [TimeZoneItem]
    @Binding var searchText: String
    
    @State private var groupedTimeZones: [String: [String]] = [:]
    @State private var sortedRegions: [String] = []
    @State private var isLoading = true
    
    var body: some View {
        Group {
            if isLoading {
                ProgressView("Cargando zonas horarias...")
            } else {
                List {
                    ForEach(sortedRegions, id: \.self) { region in
                        Section(header: Text(region)) {
                            ForEach(groupedTimeZones[region] ?? [], id: \.self) { identifier in
                                Button(action: {
                                    addTimeZone(identifier: identifier)
                                }) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(formatTimeZoneName(identifier))
                                            .foregroundColor(.primary)
                                        Text(identifier)
                                            .font(.caption)
                                            .foregroundColor(.gray)
                                    }
                                }
                            }
                        }
                    }
                }
                .listStyle(InsetGroupedListStyle())
                .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Buscar ciudad o región")
                .onChange(of: searchText) { _ in
                    // Filtrado asíncrono para no bloquear UI
                    filterTimeZones()
                }
            }
        }
        .navigationTitle("Seleccionar Zona")
        .task {
            // Cargar zonas en background al iniciar la vista
            await loadTimeZones()
        }
    }
    
    // Carga inicial de datos
    func loadTimeZones() async {
        let allIdentifiers = TimeZone.knownTimeZoneIdentifiers
        
        // Procesar en background
        let (grouped, regions) = processTimeZones(identifiers: allIdentifiers, filter: "")
        
        await MainActor.run {
            self.groupedTimeZones = grouped
            self.sortedRegions = regions
            self.isLoading = false
        }
    }
    
    // Filtrado optimizado
    func filterTimeZones() {
        let currentSearch = searchText
        DispatchQueue.global(qos: .userInitiated).async {
            let allIdentifiers = TimeZone.knownTimeZoneIdentifiers
            let (grouped, regions) = processTimeZones(identifiers: allIdentifiers, filter: currentSearch)
            
            DispatchQueue.main.async {
                self.groupedTimeZones = grouped
                self.sortedRegions = regions
            }
        }
    }
    
    // Lógica de procesamiento de zonas horarias (Pura)
    func processTimeZones(identifiers: [String], filter: String) -> ([String: [String]], [String]) {
        var grouped = [String: [String]]()
        
        for id in identifiers {
            if filter.isEmpty || id.localizedCaseInsensitiveContains(filter) {
                let components = id.split(separator: "/")
                if let region = components.first, components.count > 1 {
                    let regionString = String(region)
                    grouped[regionString, default: []].append(id)
                }
            }
        }
        
        let regions = grouped.keys.sorted()
        return (grouped, regions)
    }
    
    func addTimeZone(identifier: String) {
        guard let timeZone = TimeZone(identifier: identifier),
              timeZones.count < 3 else { return }
        
        if !timeZones.contains(where: { $0.timeZone.identifier == identifier }) {
            let name = formatTimeZoneName(identifier)
            timeZones.append(TimeZoneItem(name: name, timeZone: timeZone))
            dismiss()
        }
    }
    
    func formatTimeZoneName(_ identifier: String) -> String {
        let components = identifier.split(separator: "/")
        if let city = components.last {
            return city.replacingOccurrences(of: "_", with: " ")
        }
        return identifier
    }
}
