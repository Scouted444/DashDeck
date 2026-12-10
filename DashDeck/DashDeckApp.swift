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
        WindowGroup {
            HomeView()
                .preferredColorScheme(.dark)
                .onAppear { UIApplication.shared.isIdleTimerDisabled = keepAwake }
                .onChange(of: keepAwake) { _, on in UIApplication.shared.isIdleTimerDisabled = on }
        }
    }
}
