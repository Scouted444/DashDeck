import SwiftUI
import AVFoundation

@main
struct DashDeckApp: App {
    @AppStorage("keepAwake") private var keepAwake = true

    init() {
        // Lets videos/music keep sound even with the silent switch on.
        try? AVAudioSession.sharedInstance().setCategory(.playback)
    }

    var body: some Scene {
        WindowGroup(id: "main") {
            HomeView()
                .themed()
                .onAppear { UIApplication.shared.isIdleTimerDisabled = keepAwake }
                .onChange(of: keepAwake) { _, on in UIApplication.shared.isIdleTimerDisabled = on }
        }
        .commands { DashCommands() }

        // Tiles popped out onto the desktop (Mac) or into their own window (iPad).
        WindowGroup("Desk Tile", id: "tile", for: String.self) { $kind in
            DeskTileWindow(kindRaw: $kind)
        }
        .handlesExternalEvents(matching: [DeskTileStore.activityType])
    }
}
