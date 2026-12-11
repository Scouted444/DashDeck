import SwiftUI
import Observation
import UIKit

// MARK: - Settings + store

/// Where a desk tile window sits (Mac).
enum DeskLevel: String, Codable, CaseIterable, Identifiable {
    case desktop, normal, onTop
    var id: String { rawValue }

    var label: String {
        switch self {
        case .desktop: return "On Desktop"
        case .normal: return "Normal Window"
        case .onTop: return "Always on Top"
        }
    }

    var symbol: String {
        switch self {
        case .desktop: return "menubar.dock.rectangle"
        case .normal: return "macwindow"
        case .onTop: return "pin.fill"
        }
    }

    /// NSWindow level: just above desktop icons, normal, or floating.
    var windowLevel: Int {
        switch self {
        case .desktop: return -2147483603 + 1 // kCGDesktopIconWindowLevel + 1
        case .normal: return 0
        case .onTop: return 3                  // NSFloatingWindowLevel
        }
    }
}

struct DeskTileSettings: Codable, Equatable {
    var opacity: Double = 1
    var level: DeskLevel = .desktop
    var size: TileSize?
    var frame: [Double]? // x, y, width, height (Mac screen coordinates)
}

/// Tiles popped out into their own windows ("desk tiles"). Remembered across launches.
@Observable
final class DeskTileStore {
    static let shared = DeskTileStore()
    static let activityType = "com.scouted444.dashdeck.tile"

    private let key = "deskTiles.v1"
    private let pinnedKey = "deskTiles.pinned.v1"

    private(set) var settings: [String: DeskTileSettings] = [:]
    /// Tiles that should be on the desktop (reopened at launch).
    private(set) var pinned: [String] = []
    /// Scene IDs that belong to desk tiles (so the main window can be told apart).
    @ObservationIgnored var tileSceneIDs: Set<String> = []
    @ObservationIgnored var terminating = false

    init() {
        let d = UserDefaults.standard
        if let data = d.data(forKey: key), let s = try? JSONDecoder().decode([String: DeskTileSettings].self, from: data) {
            settings = s
        }
        pinned = d.stringArray(forKey: pinnedKey) ?? []
        NotificationCenter.default.addObserver(forName: UIApplication.willTerminateNotification, object: nil, queue: .main) { [weak self] _ in
            self?.terminating = true
        }
    }

    /// Popping tiles out needs multiple windows: Mac and iPad, not iPhone.
    static var isSupported: Bool { UIApplication.shared.supportsMultipleScenes && UIDevice.current.userInterfaceIdiom != .phone }

    func settings(for kind: DashAppKind) -> DeskTileSettings { settings[kind.rawValue] ?? DeskTileSettings() }

    func update(_ kind: DashAppKind, _ change: (inout DeskTileSettings) -> Void) {
        var s = settings(for: kind)
        change(&s)
        guard s != settings[kind.rawValue] else { return }
        settings[kind.rawValue] = s
        if let data = try? JSONEncoder().encode(settings) { UserDefaults.standard.set(data, forKey: key) }
    }

    func pin(_ kind: DashAppKind) {
        guard !pinned.contains(kind.rawValue) else { return }
        pinned.append(kind.rawValue)
        UserDefaults.standard.set(pinned, forKey: pinnedKey)
    }

    func unpin(_ kind: DashAppKind) {
        guard !terminating else { return } // quitting closes windows; keep them for next launch
        pinned.removeAll { $0 == kind.rawValue }
        UserDefaults.standard.set(pinned, forKey: pinnedKey)
    }

    func size(for kind: DashAppKind) -> TileSize {
        settings(for: kind).size ?? DashboardStore.shared.size(of: kind) ?? kind.defaultSize
    }

    /// Window content size for a tile size (points), plus room for the title bar strip.
    static func windowSize(for size: TileSize) -> CGSize {
        let cell: CGFloat = 210, gap: CGFloat = 12, top: CGFloat = titlebarInset
        switch size {
        case .small: return CGSize(width: cell, height: cell * 0.92 + top)
        case .wide: return CGSize(width: cell * 2 + gap, height: cell * 0.92 + top)
        case .large: return CGSize(width: cell * 2 + gap, height: cell * 0.92 * 2 + gap + top)
        }
    }

    static var titlebarInset: CGFloat {
        #if targetEnvironment(macCatalyst)
        return 28
        #else
        return 0
        #endif
    }

    /// Brings the main DashDeck window forward and opens an app in it.
    func openInMainWindow(_ kind: DashAppKind, openWindow: OpenWindowAction) {
        HomeRouter.shared.opened = kind
        let main = UIApplication.shared.openSessions.first { !tileSceneIDs.contains($0.persistentIdentifier) && $0.scene != nil }
        if let main {
            UIApplication.shared.requestSceneSessionActivation(main, userActivity: nil, options: nil, errorHandler: nil)
        } else {
            openWindow(id: "main")
        }
    }
}

// MARK: - The tile window

/// Content of a popped-out tile window.
struct DeskTileWindow: View {
    @Binding var kindRaw: String?

    private let desk = DeskTileStore.shared
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismissWindow) private var dismissWindow
    @State private var scene: UIWindowScene?
    private let frameTimer = Timer.publish(every: 2, on: .main, in: .common).autoconnect()

    private var kind: DashAppKind? { kindRaw.flatMap(DashAppKind.init(rawValue:)) }

    var body: some View {
        Group {
            if let kind {
                let s = desk.settings(for: kind)
                TileContainer(tile: DashTile(kind: kind, size: desk.size(for: kind)))
                    .padding(.top, DeskTileStore.titlebarInset)
                    .opacity(Self.usesWindowAlpha ? 1 : s.opacity) // iPad: fade the tile itself
                    .contextMenu { menu(for: kind) }
                    .onTapGesture(count: 2) { desk.openInMainWindow(kind, openWindow: openWindow) }
                    .onAppear {
                        desk.pin(kind)
                        LocationService.shared.start()
                        SpotifyService.shared.start()
                    }
                    .onDisappear { desk.unpin(kind) }
                    .onChange(of: s) { _, _ in applyWindowStyle(resize: false) }
            } else {
                Color.clear
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.clear)
        .background(SceneReader { scene = $0; applyWindowStyle(resize: true) })
        .onContinueUserActivity(DeskTileStore.activityType) { activity in
            // A tile dragged out of the main window lands here.
            if let raw = activity.userInfo?["kind"] as? String { kindRaw = raw }
        }
        .onChange(of: kindRaw) { _, _ in applyWindowStyle(resize: true) }
        .onReceive(frameTimer) { _ in saveFrame() }
        .themed()
    }

    @ViewBuilder
    private func menu(for kind: DashAppKind) -> some View {
        Picker(selection: Binding(get: { desk.settings(for: kind).opacity },
                                  set: { v in desk.update(kind) { $0.opacity = v } })) {
            ForEach([1.0, 0.9, 0.75, 0.6, 0.45, 0.3], id: \.self) { v in
                Text(v == 1 ? "Solid (100%)" : "\(Int(v * 100))%").tag(v)
            }
        } label: { Label("Opacity", systemImage: "circle.lefthalf.filled") }
        .pickerStyle(.menu)

        #if targetEnvironment(macCatalyst)
        Picker(selection: Binding(get: { desk.settings(for: kind).level },
                                  set: { v in desk.update(kind) { $0.level = v } })) {
            ForEach(DeskLevel.allCases) { l in Label(l.label, systemImage: l.symbol).tag(l) }
        } label: { Label("Position", systemImage: "square.stack.3d.up") }
        .pickerStyle(.menu)
        #endif

        Picker(selection: Binding(get: { desk.size(for: kind) },
                                  set: { v in desk.update(kind) { $0.size = v; $0.frame = nil }; applyWindowStyle(resize: true) })) {
            ForEach(TileSize.allCases) { s in Label(s.label, systemImage: s.symbol).tag(s) }
        } label: { Label("Size", systemImage: "arrow.up.left.and.arrow.down.right") }
        .pickerStyle(.menu)

        Divider()
        Button { desk.openInMainWindow(kind, openWindow: openWindow) } label: {
            Label("Open \(kind.title) in DashDeck", systemImage: "arrow.up.forward.app")
        }
        Button(role: .destructive) { dismissWindow() } label: { Label("Remove from Desktop", systemImage: "xmark") }
    }

    private static var usesWindowAlpha: Bool {
        #if targetEnvironment(macCatalyst)
        return true
        #else
        return false
        #endif
    }

    private func applyWindowStyle(resize: Bool) {
        guard let scene, let kind else { return }
        desk.tileSceneIDs.insert(scene.session.persistentIdentifier)
        let s = desk.settings(for: kind)
        let size = DeskTileStore.windowSize(for: desk.size(for: kind))
        scene.title = kind.title
        scene.sizeRestrictions?.minimumSize = CGSize(width: 170, height: 150 + DeskTileStore.titlebarInset)
        scene.sizeRestrictions?.maximumSize = CGSize(width: 1200, height: 1200)
        #if targetEnvironment(macCatalyst)
        if resize {
            let current = scene.effectiveGeometry.systemFrame
            let frame: CGRect
            if let f = s.frame, f.count == 4 {
                frame = CGRect(x: f[0], y: f[1], width: f[2], height: f[3])
            } else {
                frame = CGRect(origin: current.origin, size: size)
            }
            scene.requestGeometryUpdate(.Mac(systemFrame: frame), errorHandler: nil)
        }
        MacWindowBridge.styleDeskTile(scene: scene, opacity: s.opacity, level: s.level)
        #endif
    }

    private func saveFrame() {
        #if targetEnvironment(macCatalyst)
        guard let scene, let kind else { return }
        let f = scene.effectiveGeometry.systemFrame
        guard f.width > 0 else { return }
        desk.update(kind) { $0.frame = [f.origin.x, f.origin.y, f.width, f.height] }
        #endif
    }
}

// MARK: - Helpers

/// Reports the UIWindowScene a SwiftUI view lives in.
struct SceneReader: UIViewRepresentable {
    let onScene: (UIWindowScene) -> Void

    func makeUIView(context: Context) -> Probe {
        let v = Probe()
        v.onScene = onScene
        v.isUserInteractionEnabled = false
        return v
    }

    func updateUIView(_ uiView: Probe, context: Context) {}

    final class Probe: UIView {
        var onScene: ((UIWindowScene) -> Void)?
        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard let scene = window?.windowScene else { return }
            DispatchQueue.main.async { self.onScene?(scene) }
        }
    }
}

#if targetEnvironment(macCatalyst)
/// Reaches the AppKit window behind a Mac Catalyst scene (via the Objective-C runtime)
/// to make desk tiles see-through, borderless-looking, and sit on the desktop.
/// Every call is checked first, so on a macOS that changes these internals it simply does nothing.
enum MacWindowBridge {
    static func nsWindow(for scene: UIWindowScene) -> NSObject? {
        guard let app = NSClassFromString("NSApplication")?.value(forKeyPath: "sharedApplication") as? NSObject,
              let windows = app.value(forKey: "windows") as? [NSObject] else { return nil }
        let mine = Set(scene.windows.map { ObjectIdentifier($0) })
        for w in windows where w.responds(to: NSSelectorFromString("uiWindows")) {
            if let ui = w.value(forKey: "uiWindows") as? [UIWindow], ui.contains(where: { mine.contains(ObjectIdentifier($0)) }) {
                return w
            }
        }
        return nil
    }

    private static func set(_ obj: NSObject, _ key: String, _ value: Any?) {
        let setter = "set" + key.prefix(1).uppercased() + key.dropFirst() + ":"
        guard obj.responds(to: NSSelectorFromString(setter)) else { return }
        obj.setValue(value, forKey: key)
    }

    static func styleDeskTile(scene: UIWindowScene, opacity: Double, level: DeskLevel) {
        scene.titlebar?.titleVisibility = .hidden
        scene.titlebar?.toolbar = nil
        for w in scene.windows {
            w.backgroundColor = .clear
            w.rootViewController?.view.backgroundColor = .clear
        }
        guard let w = nsWindow(for: scene) else { return }
        set(w, "alphaValue", opacity)
        set(w, "opaque", false)
        if let clear = NSClassFromString("NSColor")?.value(forKey: "clearColor") { set(w, "backgroundColor", clear) }
        set(w, "titlebarAppearsTransparent", true)
        set(w, "movableByWindowBackground", true)
        set(w, "level", level.windowLevel)
        // On Desktop: show on every Space, don't move with Mission Control, skip ⌘` cycling.
        set(w, "collectionBehavior", level == .desktop ? (1 << 0) | (1 << 4) | (1 << 6) : 0)
        if let mask = w.value(forKey: "styleMask") as? UInt { set(w, "styleMask", mask | (1 << 15)) } // full-size content
    }
}
#endif
