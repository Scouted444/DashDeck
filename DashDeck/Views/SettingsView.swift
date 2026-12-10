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

                Section {
                    Toggle(isOn: $keepAwake) { SettingsRow(symbol: "sun.max.fill", color: .yellow, title: "Keep Screen On") }
                } footer: {
                    Text("Stops the phone from locking while DashDeck is open — handy on a dash mount.")
                }

                Section {
                    Button { LocationService.shared.resetTrip() } label: {
                        SettingsRow(symbol: "arrow.counterclockwise", color: .blue, title: "Reset Trip & Max Speed")
                    }
                    Button { DashboardStore.shared.reset() } label: {
                        SettingsRow(symbol: "square.grid.2x2", color: .gray, title: "Reset Home Screen Layout")
                    }
                }

                Section("CarPlay") {
                    Text("**Dash, Music and Spotify** tabs appear in CarPlay when DashDeck has Apple's CarPlay audio entitlement.")
                    Text("**Clock and Weather widgets** work on any car with iOS 26+: on the CarPlay Dashboard, swipe left and add them.")
                    Text("Photos and videos stay on the phone — Apple doesn't let apps show them on the car screen.")
                        .foregroundStyle(.secondary)
                }
                .font(.footnote)
            }
            .navigationTitle("Settings")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.bold() } }
            .onChange(of: useFahrenheit) { _, _ in WidgetCenter.shared.reloadAllTimelines() }
            .onChange(of: use24h) { _, _ in WidgetCenter.shared.reloadAllTimelines() }
        }
        .preferredColorScheme(.dark)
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
