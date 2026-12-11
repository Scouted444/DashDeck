import SwiftUI
import WidgetKit

struct SettingsView: View {
    @AppStorage("useMPH", store: SharedStore.defaults) private var useMPH = true
    @AppStorage("useFahrenheit", store: SharedStore.defaults) private var useFahrenheit = true
    @AppStorage("use24h", store: SharedStore.defaults) private var use24h = false
    @AppStorage("keepAwake") private var keepAwake = true
    @Environment(\.dismiss) private var dismiss
    private let spotify = SpotifyService.shared

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    NavigationLink {
                        ScrollView { SpotifySetupView().padding() }
                            .background(DashBackground())
                            .navigationTitle("Spotify")
                    } label: {
                        SettingsRow(symbol: "waveform", color: Color(red: 0.12, green: 0.84, blue: 0.38),
                                    title: "Spotify", value: spotify.isConnected ? "Connected" : "Not connected")
                    }
                }

                Section {
                    NavigationLink {
                        ThemePickerView()
                    } label: {
                        SettingsRow(symbol: "paintpalette.fill", color: .purple,
                                    title: "Theme", value: ThemeStore.shared.current.name)
                    }
                }

                Section("Units") {
                    Picker(selection: $useMPH) {
                        Text("mph").tag(true)
                        Text("km/h").tag(false)
                    } label: { SettingsRow(symbol: "speedometer", color: .red, title: "Speed") }
                    Picker(selection: $useFahrenheit) {
                        Text("°F").tag(true)
                        Text("°C").tag(false)
                    } label: { SettingsRow(symbol: "thermometer.medium", color: .cyan, title: "Temperature") }
                    Toggle(isOn: $use24h) { SettingsRow(symbol: "clock.fill", color: .orange, title: "24-Hour Clock") }
                }

                #if !targetEnvironment(macCatalyst)
                Section {
                    Toggle(isOn: $keepAwake) { SettingsRow(symbol: "sun.max.fill", color: .yellow, title: "Keep Screen On") }
                } footer: {
                    Text("Stops the phone from locking while DashDeck is open — handy on a dash mount.")
                }
                #endif

                Section {
                    NavigationLink {
                        CreditsView()
                    } label: {
                        SettingsRow(symbol: "heart.fill", color: .pink, title: "Credits & Licenses")
                    }
                }

                Section {
                    #if !targetEnvironment(macCatalyst)
                    Button { LocationService.shared.resetTrip() } label: {
                        SettingsRow(symbol: "arrow.counterclockwise", color: .blue, title: "Reset Trip & Max Speed")
                    }
                    #endif
                    Button { DashboardStore.shared.reset() } label: {
                        SettingsRow(symbol: "square.grid.2x2", color: .gray, title: "Reset Home Screen Layout")
                    }
                }

                #if !targetEnvironment(macCatalyst)
                Section("CarPlay") {
                    Text("**Widgets** work in any car with iOS 26+ — Clock, Weather and **Spotify** (with play/pause and skip on touchscreen cars). Add them in iPhone Settings → General → CarPlay → your car, or swipe on the CarPlay Dashboard.")
                    Text("**Dash, Music and Spotify tabs** appear in CarPlay when DashDeck has Apple's CarPlay audio entitlement (not available to sideloaded builds).")
                    Text("Photos and videos stay on the phone — Apple doesn't let apps show them on the car screen.")
                        .foregroundStyle(.secondary)
                }
                .font(.footnote)
                #endif
            }
            .navigationTitle("Settings")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.bold() } }
            .onChange(of: useFahrenheit) { _, _ in WidgetCenter.shared.reloadAllTimelines() }
            .onChange(of: use24h) { _, _ in WidgetCenter.shared.reloadAllTimelines() }
        }
        .themed()
    }
}

private struct SettingsRow: View {
    let symbol: String
    let color: Color
    let title: String
    var value: String? = nil

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(color.gradient, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            Text(title).foregroundStyle(.primary)
            if let value {
                Spacer()
                Text(value).foregroundStyle(.secondary)
            }
        }
    }
}

/// Credits for the open-source remakes the Retro & Classic themes use (MIT license notices).
struct CreditsView: View {
    var body: some View {
        List {
            Section {
                Text("The Retro & Classic themes are built on these open-source remakes. DashDeck isn't affiliated with or endorsed by Microsoft or Apple.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            ForEach(Credits.items) { item in
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.name).font(.headline)
                        Text(item.usedFor).font(.subheadline).foregroundStyle(.secondary)
                        Text(item.copyright + " · MIT License").font(.caption).foregroundStyle(.secondary)
                        if let url = URL(string: item.url) { Link(item.url, destination: url).font(.caption) }
                    }
                }
            }
            Section("MIT License") {
                Text(Credits.mitText).font(.caption2).foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Credits")
    }
}
