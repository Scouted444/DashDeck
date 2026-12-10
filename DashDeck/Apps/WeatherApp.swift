import SwiftUI

struct WeatherTile: View {
    private let weather = WeatherService.shared
    private let location = LocationService.shared
    @AppStorage("useFahrenheit", store: SharedStore.defaults) private var useF = true

    var body: some View {
        Group {
            if let w = weather.current {
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Spacer()
                        Image(systemName: WeatherAPI.symbol(for: w.code))
                            .symbolRenderingMode(.multicolor)
                            .font(.system(size: 34))
                    }
                    Spacer(minLength: 0)
                    Text(Units.temp(w.temperatureC, fahrenheit: useF))
                        .font(.system(size: 50, weight: .semibold, design: .rounded))
                    Text("\(WeatherAPI.label(for: w.code)) · H \(Units.temp(w.highC, fahrenheit: useF)) L \(Units.temp(w.lowC, fahrenheit: useF))")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            } else {
                VStack(spacing: 6) {
                    ProgressView()
                    Text(location.hasFix ? "Loading…" : "Needs location").font(.caption).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .task(id: location.hasFix) {
            if let c = location.location?.coordinate { await weather.refresh(for: c) }
        }
    }
}

struct WeatherFullView: View {
    private let weather = WeatherService.shared
    private let location = LocationService.shared
    @AppStorage("useFahrenheit", store: SharedStore.defaults) private var useF = true
    @AppStorage("useMPH", store: SharedStore.defaults) private var useMPH = true

    var body: some View {
        VStack(spacing: 18) {
            if let w = weather.current {
                Image(systemName: WeatherAPI.symbol(for: w.code))
                    .symbolRenderingMode(.multicolor)
                    .font(.system(size: 110))
                Text(Units.temp(w.temperatureC, fahrenheit: useF))
                    .font(.system(size: 96, weight: .semibold, design: .rounded))
                Text(WeatherAPI.label(for: w.code)).font(.title2)
                HStack(spacing: 24) {
                    Label("H \(Units.temp(w.highC, fahrenheit: useF))", systemImage: "arrow.up")
                    Label("L \(Units.temp(w.lowC, fahrenheit: useF))", systemImage: "arrow.down")
                    Label(useMPH ? "\(Int(w.windKmh / 1.609)) mph" : "\(Int(w.windKmh)) km/h", systemImage: "wind")
                }
                .font(.title3)
                .foregroundStyle(.secondary)
                Text("Updated \(w.fetched.formatted(date: .omitted, time: .shortened))")
                    .font(.footnote)
                    .foregroundStyle(.tertiary)
            } else if let err = weather.errorMessage {
                ContentUnavailableView("No weather", systemImage: "cloud.slash", description: Text(err))
            } else {
                ProgressView("Getting your location…")
            }
            Text("Weather data by Open-Meteo.com").font(.caption2).foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(DashBackground())
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { if let c = location.location?.coordinate { await weather.refresh(for: c, force: true) } }
                } label: {
                    if weather.isLoading { ProgressView() } else { Image(systemName: "arrow.clockwise") }
                }
            }
        }
        .task(id: location.hasFix) {
            if let c = location.location?.coordinate { await weather.refresh(for: c) }
        }
    }
}
