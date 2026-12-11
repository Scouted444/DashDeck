import SwiftUI

struct HomeView: View {
    private let store = DashboardStore.shared
    private let location = LocationService.shared

    @Bindable private var router = HomeRouter.shared
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        HeaderView()

                        if store.visibleTiles.isEmpty {
                            emptyState
                        } else {
                            DashGrid(columns: geo.size.width > 1300 ? 6 : geo.size.width > 700 ? 4 : 2, spacing: 12) {
                                ForEach(store.visibleTiles) { tile in
                                    TileContainer(tile: tile, editing: router.editing)
                                        .tileSize(tile.size)
                                        .onTapGesture { if !router.editing { router.opened = tile.kind } }
                                        .modifier(TileInteractions(tile: tile, editing: router.editing, store: store,
                                                                   startEditing: { withAnimation(.snappy) { router.editing = true } }))
                                }
                            }
                            .animation(.spring(duration: 0.35), value: store.visibleTiles)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, router.editing ? 110 : 30)
                }
                .scrollIndicators(.hidden)
            }
            .background(DashBackground())
            .toolbar {
                if !router.editing {
                    ToolbarItemGroup(placement: .topBarTrailing) {
                        Button { router.showLibrary = true } label: { Image(systemName: "plus") }
                        Menu {
                            Button { withAnimation(.snappy) { router.editing = true } } label: {
                                Label("Edit Home Screen", systemImage: "square.grid.2x2")
                            }
                            Menu {
                                ForEach([("Modern", Theme.modern), ("Retro & Classic", Theme.classics)], id: \.0) { group in
                                    Section(group.0) {
                                        ForEach(group.1) { t in
                                            Button { withAnimation(.easeInOut(duration: 0.3)) { ThemeStore.shared.select(t) } } label: {
                                                Label(t.name, systemImage: ThemeStore.shared.current.id == t.id ? "checkmark" : "circle.fill")
                                            }
                                        }
                                    }
                                }
                            } label: { Label("Theme", systemImage: "paintpalette") }
                            Button { router.showSettings = true } label: { Label("Settings", systemImage: "gearshape") }
                        } label: { Image(systemName: "ellipsis") }
                    }
                }
            }
            .overlay(alignment: .bottom) { if router.editing { editBar } }
            .sheet(isPresented: $router.showLibrary) { AppLibraryView() }
            .sheet(isPresented: $router.showSettings) { SettingsView() }
            .fullScreenCover(item: $router.opened) { kind in AppHost(kind: kind) }
            .onOpenURL { url in
                // dashdeck://weather etc. (used by widgets)
                if let k = DashAppKind(rawValue: url.host ?? "") { router.opened = k }
            }
            .onChange(of: router.popOut) { _, kind in
                // Menu bar "Pop Out" requests
                guard let kind else { return }
                openWindow(id: "tile", value: kind.rawValue)
                router.popOut = nil
            }
            .background(SceneReader(onScene: Self.configureMainWindow))
        }
        .task {
            reopenDeskTiles()
            location.start()
            SpotifyService.shared.start()
        }
    }

    /// Puts back the tiles that were on the desktop last time.
    private func reopenDeskTiles() {
        guard DeskTileStore.isSupported else { return }
        for raw in DeskTileStore.shared.pinned where DashAppKind(rawValue: raw)?.isAvailable == true {
            openWindow(id: "tile", value: raw) // brings an existing one forward instead of duplicating
        }
    }

    /// Mac: sensible minimum size and a clean, title-less title bar for the main window.
    private static func configureMainWindow(_ scene: UIWindowScene) {
        #if targetEnvironment(macCatalyst)
        scene.sizeRestrictions?.minimumSize = CGSize(width: 720, height: 560)
        scene.titlebar?.titleVisibility = .hidden
        scene.titlebar?.toolbarStyle = .unifiedCompact
        #endif
    }

    private var editBar: some View {
        HStack(spacing: 12) {
            Button { router.showLibrary = true } label: {
                Label("Add App", systemImage: "plus").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            Button { withAnimation(.snappy) { router.editing = false } } label: {
                Text("Done").bold().frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
        .controlSize(.large)
        .padding(12)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No apps yet", systemImage: "square.grid.2x2")
        } description: {
            Text("Add Clock, Maps, Music, Spotify and more.")
        } actions: {
            Button("Add Apps") { router.showLibrary = true }.buttonStyle(.borderedProminent)
        }
        .padding(.top, 60)
    }
}

/// Editing: drag to reorder. Not editing: long-press menu with sizes.
private struct TileInteractions: ViewModifier {
    let tile: DashTile
    let editing: Bool
    let store: DashboardStore
    let startEditing: () -> Void
    @Environment(\.openWindow) private var openWindow

    private var popOutTitle: String {
        #if targetEnvironment(macCatalyst)
        return "Pop Out to Desktop"
        #else
        return "Open in New Window"
        #endif
    }

    /// Dragging a tile out of the window opens it as a desk tile.
    private func dragItem() -> NSItemProvider {
        let activity = NSUserActivity(activityType: DeskTileStore.activityType)
        activity.targetContentIdentifier = DeskTileStore.activityType
        activity.userInfo = ["kind": tile.kind.rawValue]
        activity.title = tile.kind.title
        let provider = NSItemProvider()
        provider.registerObject(activity, visibility: .all)
        provider.suggestedName = tile.kind.title
        return provider
    }

    @ViewBuilder
    func body(content: Content) -> some View {
        if editing {
            content
                .draggable(tile.kind.rawValue)
                .dropDestination(for: String.self) { items, _ in
                    guard let raw = items.first, let dragged = DashAppKind(rawValue: raw) else { return false }
                    store.move(dragged, to: tile.kind)
                    return true
                }
        } else if DeskTileStore.isSupported {
            content
                .onDrag { dragItem() }
                .contextMenu { menuItems(popOut: true) }
        } else {
            content.contextMenu { menuItems(popOut: false) }
        }
    }

    @ViewBuilder
    private func menuItems(popOut: Bool) -> some View {
        if popOut {
            Button { openWindow(id: "tile", value: tile.kind.rawValue) } label: {
                Label(popOutTitle, systemImage: "rectangle.portrait.and.arrow.forward")
            }
            Divider()
        }
        menuCore()
    }

    @ViewBuilder
    private func menuCore() -> some View {
        Group {
                Picker("Size", selection: Binding(get: { tile.size }, set: { store.setSize(tile.kind, $0) })) {
                    ForEach(TileSize.allCases) { s in Label(s.label, systemImage: s.symbol).tag(s) }
                }
                .pickerStyle(.menu)
                Button { startEditing() } label: { Label("Edit Home Screen", systemImage: "square.grid.2x2") }
                Divider()
                Button(role: .destructive) { store.remove(tile.kind) } label: {
                    Label("Remove", systemImage: "minus.circle")
                }
            }
        }
}

private struct HeaderView: View {
    private let weather = WeatherService.shared
    private let themes = ThemeStore.shared
    @AppStorage("useFahrenheit", store: SharedStore.defaults) private var useF = true

    var body: some View {
        TimelineView(.everyMinute) { ctx in
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(ctx.date, format: .dateTime.weekday(.wide).month(.wide).day())
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                    Text(greeting(ctx.date))
                        .font(.dash(32, .bold))
                }
                .foregroundStyle(themes.current.headerInk ?? .primary)
                .shadow(color: themes.current.headerInk == .white ? .black.opacity(0.35) : .clear, radius: 3, y: 1)
                Spacer()
                if let w = weather.current {
                    HStack(spacing: 6) {
                        Image(systemName: WeatherAPI.symbol(for: w.code)).symbolRenderingMode(.multicolor)
                        Text(Units.temp(w.temperatureC, fahrenheit: useF)).fontWeight(.semibold)
                    }
                    .font(.title3)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .foregroundStyle(themes.current.headerInk ?? .primary)
                    .background((themes.current.headerInk ?? .primary).opacity(0.14), in: Capsule())
                }
            }
        }
    }

    private func greeting(_ d: Date) -> String {
        switch Calendar.current.component(.hour, from: d) {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        case 17..<22: return "Good evening"
        default: return "Late drive?"
        }
    }
}

struct DashBackground: View {
    private let themes = ThemeStore.shared
    var body: some View {
        themes.current.background
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 0.4), value: themes.current.id)
    }
}

/// Applies the selected theme's light/dark mode and accent color.
struct ThemedModifier: ViewModifier {
    private let themes = ThemeStore.shared
    func body(content: Content) -> some View {
        content
            .preferredColorScheme(themes.current.scheme)
            .tint(themes.current.accent)
            .fontDesign(themes.current.fontDesign)
    }
}

extension View {
    func themed() -> some View { modifier(ThemedModifier()) }
}

/// Full-screen wrapper an app opens in.
struct AppHost: View {
    let kind: DashAppKind
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            kind.fullView
                .navigationTitle(kind.title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button { dismiss() } label: {
                            Image(systemName: "chevron.down")
                                .fontWeight(.semibold)
                        }
                    }
                }
        }
        .themed()
    }
}

extension DashAppKind {
    /// Live preview shown on the home grid.
    @ViewBuilder func tile(_ size: TileSize) -> some View {
        switch self {
        case .clock: ClockTile(size: size)
        case .map: MapTile(size: size)
        case .music: MusicTile(size: size)
        case .spotify: SpotifyTile(size: size)
        case .photos: PhotosTile(size: size)
        case .videos: VideosTile(size: size)
        case .speed: SpeedTile(size: size)
        case .weather: WeatherTile(size: size)
        case .compass: CompassTile(size: size)
        }
    }

    /// The full app.
    @ViewBuilder var fullView: some View {
        switch self {
        case .clock: ClockFullView()
        case .map: MapFullView()
        case .music: MusicFullView()
        case .spotify: SpotifyFullView()
        case .photos: PhotosFullView()
        case .videos: VideosFullView()
        case .speed: SpeedFullView()
        case .weather: WeatherFullView()
        case .compass: CompassFullView()
        }
    }
}

/// Home screen state that the Mac menu bar (and iPad keyboard shortcuts) can drive.
@Observable
final class HomeRouter {
    static let shared = HomeRouter()
    var editing = false
    var showLibrary = false
    var showSettings = false
    /// App opened full screen in the main window.
    var opened: DashAppKind?
    /// Tile the menu bar asked to pop out.
    var popOut: DashAppKind?
}

/// Menu bar commands (Mac) / keyboard shortcuts (iPad with keyboard).
struct DashCommands: Commands {
    var body: some Commands {
        CommandMenu("Dashboard") {
            Button("Add App…") { HomeRouter.shared.showLibrary = true }
                .keyboardShortcut("a", modifiers: [.command, .shift])
            Button("Edit Home Screen") { withAnimation(.snappy) { HomeRouter.shared.editing.toggle() } }
                .keyboardShortcut("e", modifiers: .command)
            Menu("Pop Out to Desktop") {
                ForEach(DashboardStore.shared.visibleTiles) { t in
                    Button(t.kind.title) { HomeRouter.shared.popOut = t.kind }
                }
            }
            Menu("Theme") {
                ForEach(Theme.modern) { t in
                    Button(t.name) { withAnimation(.easeInOut(duration: 0.3)) { ThemeStore.shared.select(t) } }
                }
                Divider()
                ForEach(Theme.classics) { t in
                    Button(t.name) { withAnimation(.easeInOut(duration: 0.3)) { ThemeStore.shared.select(t) } }
                }
            }
            Divider()
            Button("Settings…") { HomeRouter.shared.showSettings = true }
                .keyboardShortcut(",", modifiers: .command)
        }
    }
}
