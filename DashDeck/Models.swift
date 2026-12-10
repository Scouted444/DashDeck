import SwiftUI
import Observation

/// Every "app" that can live on the dashboard.
enum DashAppKind: String, CaseIterable, Codable, Identifiable {
    case clock, map, music, spotify, photos, videos, speed, weather, compass

    var id: String { rawValue }

    var title: String {
        switch self {
        case .clock: return "Clock"
        case .map: return "Maps"
        case .music: return "Music"
        case .spotify: return "Spotify"
        case .photos: return "Photos"
        case .videos: return "Videos"
        case .speed: return "Speed"
        case .weather: return "Weather"
        case .compass: return "Compass"
        }
    }

    var symbol: String {
        switch self {
        case .clock: return "clock.fill"
        case .map: return "map.fill"
        case .music: return "music.note"
        case .spotify: return "waveform"
        case .photos: return "photo.on.rectangle.angled"
        case .videos: return "play.rectangle.fill"
        case .speed: return "speedometer"
        case .weather: return "cloud.sun.fill"
        case .compass: return "location.north.line.fill"
        }
    }

    var tint: Color {
        switch self {
        case .clock: return .orange
        case .map: return .green
        case .music: return .pink
        case .spotify: return Color(red: 0.12, green: 0.84, blue: 0.38)
        case .photos: return .yellow
        case .videos: return .blue
        case .speed: return .red
        case .weather: return .cyan
        case .compass: return .indigo
        }
    }

    var blurb: String {
        switch self {
        case .clock: return "Big digital and analog clock"
        case .map: return "Live map, search places, routes"
        case .music: return "Apple Music library and playlists"
        case .spotify: return "Control Spotify, playlists, liked songs"
        case .photos: return "Slideshow and photo browser"
        case .videos: return "Videos from Photos or Files"
        case .speed: return "GPS speedometer, max speed, trip"
        case .weather: return "Conditions and the next few hours"
        case .compass: return "Heading and direction"
        }
    }

    var defaultSize: TileSize {
        switch self {
        case .clock, .music, .spotify, .photos: return .wide
        case .map: return .large
        default: return .small
        }
    }

    /// Whether this app works on the current device.
    /// Macs have no GPS speed or compass, and Apple's music player API doesn't play on Mac.
    var isAvailable: Bool {
        #if targetEnvironment(macCatalyst)
        return ![.speed, .compass, .music].contains(self)
        #else
        return true
        #endif
    }

    static var available: [DashAppKind] { allCases.filter(\.isAvailable) }

    /// Tiles whose content runs edge to edge (label floats on top).
    var isFullBleed: Bool { self == .map || self == .photos || self == .videos }
}

enum TileSize: String, Codable, CaseIterable, Identifiable {
    case small, wide, large

    var id: String { rawValue }
    var columns: Int { self == .small ? 1 : 2 }
    var rows: Int { self == .large ? 2 : 1 }

    var label: String {
        switch self {
        case .small: return "Small"
        case .wide: return "Wide"
        case .large: return "Large"
        }
    }

    var symbol: String {
        switch self {
        case .small: return "square"
        case .wide: return "rectangle"
        case .large: return "square.grid.2x2"
        }
    }
}

struct DashTile: Codable, Identifiable, Hashable {
    var kind: DashAppKind
    var size: TileSize
    var id: String { kind.rawValue }
}

/// Which tiles are on the home screen, their sizes and order. Saved automatically.
@Observable
final class DashboardStore {
    static let shared = DashboardStore()
    private static let key = "tiles.v2"
    private static let legacyKey = "installedApps.v1"

    static var defaultLayout: [DashTile] {
        #if targetEnvironment(macCatalyst)
        return [
            DashTile(kind: .clock, size: .wide),
            DashTile(kind: .weather, size: .wide),
            DashTile(kind: .map, size: .large),
            DashTile(kind: .spotify, size: .wide),
            DashTile(kind: .photos, size: .large),
            DashTile(kind: .videos, size: .wide)
        ]
        #else
        return [
            DashTile(kind: .clock, size: .wide),
            DashTile(kind: .weather, size: .small),
            DashTile(kind: .speed, size: .small),
            DashTile(kind: .map, size: .large),
            DashTile(kind: .music, size: .wide),
            DashTile(kind: .photos, size: .wide)
        ]
        #endif
    }

    var tiles: [DashTile] {
        didSet { save() }
    }

    init() {
        let d = UserDefaults.standard
        if let data = d.data(forKey: Self.key),
           let list = try? JSONDecoder().decode([DashTile].self, from: data) {
            tiles = list
        } else if let data = d.data(forKey: Self.legacyKey),
                  let kinds = try? JSONDecoder().decode([DashAppKind].self, from: data) {
            tiles = kinds.map { DashTile(kind: $0, size: $0.defaultSize) } // v1 → v2
        } else {
            tiles = Self.defaultLayout
        }
    }

    /// Tiles that can show on this device.
    var visibleTiles: [DashTile] { tiles.filter { $0.kind.isAvailable } }

    func isInstalled(_ k: DashAppKind) -> Bool { tiles.contains { $0.kind == k } }
    func size(of k: DashAppKind) -> TileSize? { tiles.first { $0.kind == k }?.size }

    func add(_ k: DashAppKind, size: TileSize? = nil) {
        if let i = tiles.firstIndex(where: { $0.kind == k }) {
            if let size { tiles[i].size = size }
            return
        }
        tiles.append(DashTile(kind: k, size: size ?? k.defaultSize))
    }

    func remove(_ k: DashAppKind) { tiles.removeAll { $0.kind == k } }

    func setSize(_ k: DashAppKind, _ size: TileSize) {
        if let i = tiles.firstIndex(where: { $0.kind == k }) { tiles[i].size = size }
    }

    /// Moves `k` into the slot currently held by `target`.
    func move(_ k: DashAppKind, to target: DashAppKind) {
        guard k != target,
              let from = tiles.firstIndex(where: { $0.kind == k }),
              let to = tiles.firstIndex(where: { $0.kind == target }) else { return }
        var list = tiles
        let t = list.remove(at: from)
        list.insert(t, at: to)
        tiles = list
    }

    func reset() { tiles = Self.defaultLayout }

    private func save() {
        if let data = try? JSONEncoder().encode(tiles) {
            UserDefaults.standard.set(data, forKey: Self.key)
        }
    }
}
