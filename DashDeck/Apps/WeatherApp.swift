import SwiftUI

struct WeatherTile: View {
    var size: TileSize = .small
    private let weather = WeatherService.shared
    private let location = LocationService.shared
    @AppStorage("useFahrenheit", store: SharedStore.defaults) private var useF = true

    var body: some View {
        Group {
            if let w = weather.current {
                switch size {
                case .small:
                    current(w, fontSize: 44)
                case .wide:
                    HStack(alignment: .bottom) {
                        current(w, fontSize: 50)
                        Spacer(minLength: 8)
                        if let hours = w.hourly, !hours.isEmpty {
                            HourStrip(hours: Array(hours.prefix(3)), useF: useF)
                        }
                    }
                case .large:
                    VStack(alignment: .leading, spacing: 12) {
                        current(w, fontSize: 64)
                            .frame(maxHeight: .infinity, alignment: .bottomLeading)
                        if let hours = w.hourly, !hours.isEmpty {
                            HourStrip(hours: Array(hours.prefix(5)), useF: useF)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))
                        }
                    }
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

    private func current(_ w: WeatherNow, fontSize: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .center, spacing: 8) {
                Text(Units.temp(w.temperatureC, fahrenheit: useF))
                    .font(.system(size: fontSize, weight: .semibold, design: .rounded))
                Image(systemName: WeatherAPI.symbol(for: w.code))
                    .symbolRenderingMode(.multicolor)
                    .font(.system(size: fontSize * 0.55))
            }
            Text("\(WeatherAPI.label(for: w.code)) · H \(Units.temp(w.highC, fahrenheit: useF)) L \(Units.temp(w.lowC, fahrenheit: useF))")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }
}

/// A few upcoming hours: time, icon, temperature.
struct HourStrip: View {
    let hours: [WeatherHour]
    let useF: Bool

    var body: some View {
        HStack(spacing: 14) {
            ForEach(hours, id: \.self) { h in
                VStack(spacing: 4) {
                    Text(h.time, format: .dateTime.hour())
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Image(systemName: WeatherAPI.symbol(for: h.code))
                        .symbolRenderingMode(.multicolor)
                        .font(.callout)
                    Text(Units.temp(h.temperatureC, fahrenheit: useF))
                        .font(.caption.weight(.semibold))
                }
            }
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
                if let hours = w.hourly, !hours.isEmpty {
                    HourStrip(hours: hours, useF: useF)
                        .padding()
                        .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 18))
                }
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
