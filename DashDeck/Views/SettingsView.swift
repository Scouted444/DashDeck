import SwiftUI
import WidgetKit

struct SettingsView: View {
    @AppStorage("useMPH", store: SharedStore.defaults) private var useMPH = true
    @AppStorage("useFahrenheit", store: SharedStore.defaults) private var useFahrenheit = true
    @AppStorage("use24h", store: SharedStore.defaults) private var use24h = false
    @AppStorage("keepAwake") private var keepAwake = true
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Units") {
                    Picker("Speed", selection: $useMPH) {
                        Text("mph").tag(true)
                        Text("km/h").tag(false)
                    }
                    Picker("Temperature", selection: $useFahrenheit) {
                        Text("°F").tag(true)
                        Text("°C").tag(false)
                    }
                    Toggle("24-hour clock", isOn: $use24h)
                }

                Section {
                    Toggle("Keep screen on", isOn: $keepAwake)
                } footer: {
                    Text("Stops the phone from locking while DashDeck is open, for when it's mounted on the dash.")
                }

                Section("Home screen") {
                    Button("Reset layout", role: .destructive) { DashboardStore.shared.reset() }
                    Button("Reset trip + max speed") { LocationService.shared.resetTrip() }
                }

                Section("CarPlay") {
                    Label("Dash, Playlists and Songs tabs appear in CarPlay when DashDeck has the CarPlay audio entitlement.", systemImage: "car.fill")
                    Label("Clock and Weather widgets show on the CarPlay Dashboard (iOS 26+): swipe left on the CarPlay Dashboard and add them.", systemImage: "square.grid.2x2.fill")
                    Label("Photos and videos stay on the phone only — Apple doesn't let apps show them on the car screen.", systemImage: "info.circle")
                }
                .font(.footnote)
            }
            .navigationTitle("Settings")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .onChange(of: useFahrenheit) { _, _ in WidgetCenter.shared.reloadAllTimelines() }
            .onChange(of: use24h) { _, _ in WidgetCenter.shared.reloadAllTimelines() }
        }
        .preferredColorScheme(.dark)
    }
}
