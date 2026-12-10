import WidgetKit
import SwiftUI

/// Widgets for the iPhone Home Screen *and* the CarPlay Dashboard (iOS 26+:
/// swipe left on the CarPlay Dashboard to add them). CarPlay uses `.systemSmall`.
@main
struct DashDeckWidgetBundle: WidgetBundle {
    var body: some Widget {
        ClockWidget()
        WeatherWidget()
        SpotifyWidget()
    }
}


// MARK: - Clock

struct ClockEntry: TimelineEntry {
    let date: Date
}

struct ClockProvider: TimelineProvider {
    func placeholder(in context: Context) -> ClockEntry { ClockEntry(date: .now) }

    func getSnapshot(in context: Context, completion: @escaping (ClockEntry) -> Void) {
        completion(ClockEntry(date: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ClockEntry>) -> Void) {
        // One entry per minute for the next hour.
        let start = Calendar.current.dateInterval(of: .minute, for: .now)?.start ?? .now
        let entries = (0..<60).map { ClockEntry(date: start.addingTimeInterval(Double($0) * 60)) }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct ClockWidgetView: View {
    let entry: ClockEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let use24h = SharedStore.use24h
        VStack(alignment: .leading, spacing: 2) {
            Image(systemName: "clock.fill").foregroundStyle(ThemeStore.saved.accent)
            Spacer(minLength: 0)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(Fmt.time(entry.date, use24h: use24h, seconds: false))
                    .font(.system(size: family == .systemSmall ? 44 : 56, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                if !use24h {
                    Text(Fmt.amPM(entry.date)).font(.caption.bold()).foregroundStyle(.secondary)
                }
            }
            Text(entry.date, format: .dateTime.weekday(.wide))
                .font(.subheadline.weight(.semibold))
            Text(entry.date, format: .dateTime.month(.wide).day())
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(.primary)
        .environment(\.colorScheme, ThemeStore.saved.scheme)
        .containerBackground(for: .widget) { ThemeStore.saved.background }
        .widgetURL(URL(string: "dashdeck://clock"))
    }
}

struct ClockWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "DashDeckClock", provider: ClockProvider()) { entry in
            ClockWidgetView(entry: entry)
        }
        .configurationDisplayName("Clock")
        .description("A big, readable clock for your dash.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - Weather

struct WeatherEntry: TimelineEntry {
    let date: Date
    let weather: WeatherNow?
}

struct WeatherProvider: TimelineProvider {
    func placeholder(in context: Context) -> WeatherEntry {
        WeatherEntry(date: .now, weather: WeatherNow(temperatureC: 21, code: 1, highC: 24, lowC: 14, windKmh: 8, fetched: .now))
    }

    func getSnapshot(in context: Context, completion: @escaping (WeatherEntry) -> Void) {
        completion(WeatherEntry(date: .now, weather: SharedStore.loadWeather() ?? placeholder(in: context).weather))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WeatherEntry>) -> Void) {
        Task {
            var w = SharedStore.loadWeather()
            if let c = SharedStore.loadLocation(), let fresh = try? await WeatherAPI.fetch(c) {
                w = fresh
                SharedStore.saveWeather(fresh)
            }
            let entry = WeatherEntry(date: .now, weather: w)
            completion(Timeline(entries: [entry], policy: .after(.now.addingTimeInterval(30 * 60))))
        }
    }
}

struct WeatherWidgetView: View {
    let entry: WeatherEntry

    var body: some View {
        Group {
            if let w = entry.weather {
                VStack(alignment: .leading, spacing: 2) {
                    Image(systemName: WeatherAPI.symbol(for: w.code))
                        .symbolRenderingMode(.multicolor)
                        .font(.title2)
                    Spacer(minLength: 0)
                    Text(Units.temp(w.temperatureC))
                        .font(.system(size: 44, weight: .semibold, design: .rounded))
                    Text(WeatherAPI.label(for: w.code))
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                    Text("H \(Units.temp(w.highC))  L \(Units.temp(w.lowC))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                VStack(spacing: 6) {
                    Image(systemName: "location.slash").font(.title2)
                    Text("Open DashDeck once to set your location")
                        .font(.caption)
                        .multilineTextAlignment(.center)
                }
            }
        }
        .foregroundStyle(.primary)
        .environment(\.colorScheme, ThemeStore.saved.scheme)
        .containerBackground(for: .widget) { ThemeStore.saved.background }
        .widgetURL(URL(string: "dashdeck://weather"))
    }
}

struct WeatherWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "DashDeckWeather", provider: WeatherProvider()) { entry in
            WeatherWidgetView(entry: entry)
        }
        .configurationDisplayName("Weather")
        .description("Current weather where you are.")
        .supportedFamilies([.systemSmall])
    }
}
