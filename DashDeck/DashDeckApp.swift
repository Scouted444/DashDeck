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
                .themed()
                .onAppear {
                    UIApplication.shared.isIdleTimerDisabled = keepAwake
                    Self.configureMacWindows()
                }
                .onChange(of: keepAwake) { _, on in UIApplication.shared.isIdleTimerDisabled = on }
        }
        .commands { DashCommands() }
    }

    /// Mac: sensible minimum window size and a clean, title-less title bar.
    private static func configureMacWindows() {
        #if targetEnvironment(macCatalyst)
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            scene.sizeRestrictions?.minimumSize = CGSize(width: 720, height: 560)
            scene.titlebar?.titleVisibility = .hidden
            scene.titlebar?.toolbarStyle = .unifiedCompact
        }
        #endif
    }
}
