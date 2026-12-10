import SwiftUI

struct HomeView: View {
    private let store = DashboardStore.shared
    private let location = LocationService.shared

    @State private var editing = false
    @State private var showLibrary = false
    @State private var showSettings = false
    @State private var opened: DashAppKind?

    private let columns = [GridItem(.adaptive(minimum: 160, maximum: 280), spacing: 14)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HeaderView()

                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(store.installed) { kind in
                            TileContainer(kind: kind, editing: editing) {
                                withAnimation(.spring) { store.remove(kind) }
                            }
                            .onTapGesture { if !editing { opened = kind } }
                            .modifier(ReorderOrMenu(kind: kind, editing: editing, store: store,
                                                    startEditing: { withAnimation { editing = true } }))
                        }

                        AddTile { showLibrary = true }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 30)
            }
            .background(DashBackground())
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showSettings = true } label: { Image(systemName: "gearshape.fill") }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(editing ? "Done" : "Edit") { withAnimation { editing.toggle() } }
                        .fontWeight(.semibold)
                }
            }
            .sheet(isPresented: $showLibrary) { AppLibraryView() }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .fullScreenCover(item: $opened) { kind in AppHost(kind: kind) }
            .onOpenURL { url in
                // dashdeck://weather etc. (used by widgets)
                if let k = DashAppKind(rawValue: url.host ?? "") { opened = k }
            }
        }
        .task { location.start() }
    }
}

/// While editing: drag tiles onto each other to reorder. Otherwise: long-press menu.
private struct ReorderOrMenu: ViewModifier {
    let kind: DashAppKind
    let editing: Bool
    let store: DashboardStore
    let startEditing: () -> Void

    @ViewBuilder
    func body(content: Content) -> some View {
        if editing {
            content
                .draggable(kind.rawValue)
                .dropDestination(for: String.self) { items, _ in
                    guard let raw = items.first, let dragged = DashAppKind(rawValue: raw) else { return false }
                    withAnimation(.spring) { store.move(dragged, to: kind) }
                    return true
                }
        } else {
            content.contextMenu {
                Button { startEditing() } label: { Label("Edit Home Screen", systemImage: "square.grid.2x2") }
                Button(role: .destructive) { withAnimation { store.remove(kind) } } label: {
                    Label("Remove \(kind.title)", systemImage: "minus.circle")
                }
            }
        }
    }
}

private struct HeaderView: View {
    var body: some View {
        TimelineView(.everyMinute) { ctx in
            VStack(alignment: .leading, spacing: 2) {
                Text(ctx.date, format: .dateTime.weekday(.wide).month(.wide).day())
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                Text(greeting(ctx.date))
                    .font(.largeTitle.bold())
            }
            .padding(.top, 4)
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
    var body: some View {
        LinearGradient(colors: [Color(red: 0.05, green: 0.06, blue: 0.10),
                                Color(red: 0.02, green: 0.02, blue: 0.04)],
                       startPoint: .top, endPoint: .bottom)
            .ignoresSafeArea()
    }
}

private struct AddTile: View {
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: "plus").font(.system(size: 30, weight: .semibold))
                Text("Add App").font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity)
            .frame(height: 180)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [8, 6]))
                    .foregroundStyle(.white.opacity(0.18))
            )
        }
        .buttonStyle(.plain)
    }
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
                            Image(systemName: "xmark.circle.fill")
                                .symbolRenderingMode(.hierarchical)
                                .font(.title2)
                        }
                    }
                }
        }
        .preferredColorScheme(.dark)
    }
}

extension DashAppKind {
    /// Small live preview shown on the home grid.
    @ViewBuilder var tile: some View {
        switch self {
        case .clock: ClockTile()
        case .map: MapTile()
        case .music: MusicTile()
        case .photos: PhotosTile()
        case .videos: VideosTile()
        case .speed: SpeedTile()
        case .weather: WeatherTile()
        case .compass: CompassTile()
        }
    }

    /// The full app.
    @ViewBuilder var fullView: some View {
        switch self {
        case .clock: ClockFullView()
        case .map: MapFullView()
        case .music: MusicFullView()
        case .photos: PhotosFullView()
        case .videos: VideosFullView()
        case .speed: SpeedFullView()
        case .weather: WeatherFullView()
        case .compass: CompassFullView()
        }
    }
}
