import SwiftUI
import Observation

/// Every "app" that can live on the dashboard.
enum DashAppKind: String, CaseIterable, Codable, Identifiable {
    case clock, map, music, photos, videos, speed, weather, compass

    var id: String { rawValue }

    var title: String {
        switch self {
        case .clock: return "Clock"
        case .map: return "Maps"
        case .music: return "Music"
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
        case .photos: return .yellow
        case .videos: return .blue
        case .speed: return .red
        case .weather: return .cyan
        case .compass: return .indigo
        }
    }

    var blurb: String {
        switch self {
        case .clock: return "Big digital + analog clock"
        case .map: return "Live map, search places, routes"
        case .music: return "Your music library, playlists, controls"
        case .photos: return "Slideshow + browse your photos"
        case .videos: return "Watch videos from Photos or Files"
        case .speed: return "GPS speedometer, max speed, trip"
        case .weather: return "Current conditions where you are"
        case .compass: return "Heading and direction"
        }
    }
}

/// Which apps are on the home screen, in what order. Saved automatically.
@Observable
final class DashboardStore {
    static let shared = DashboardStore()
    static let defaultLayout: [DashAppKind] = [.clock, .map, .music, .speed, .weather, .photos]

    private static let key = "installedApps.v1"

    var installed: [DashAppKind] {
        didSet { save() }
    }

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.key),
           let list = try? JSONDecoder().decode([DashAppKind].self, from: data) {
            installed = list
        } else {
            installed = DashboardStore.defaultLayout
        }
    }

    var available: [DashAppKind] { DashAppKind.allCases.filter { !installed.contains($0) } }

    func isInstalled(_ k: DashAppKind) -> Bool { installed.contains(k) }

    func add(_ k: DashAppKind) {
        guard !installed.contains(k) else { return }
        installed.append(k)
    }

    func remove(_ k: DashAppKind) {
        installed.removeAll { $0 == k }
    }

    /// Moves `k` into the slot currently held by `target`.
    func move(_ k: DashAppKind, to target: DashAppKind) {
        guard k != target,
              let from = installed.firstIndex(of: k),
              let to = installed.firstIndex(of: target) else { return }
        var list = installed
        list.remove(at: from)
        list.insert(k, at: to)
        installed = list
    }

    func reset() { installed = DashboardStore.defaultLayout }

    private func save() {
        if let data = try? JSONEncoder().encode(installed) {
            UserDefaults.standard.set(data, forKey: Self.key)
        }
    }
}
