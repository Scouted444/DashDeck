import SwiftUI
import Observation
#if canImport(WidgetKit)
import WidgetKit
#endif

/// A look for the whole app (and the widgets).
struct Theme: Identifiable, Equatable {
    let id: String
    let name: String
    let scheme: ColorScheme
    let bgTop: Color
    let bgBottom: Color
    let glow: Color
    let glow2: Color
    let tile: Color
    let tileStroke: Color
    let accent: Color
    /// Frosted-glass tiles over the background instead of solid ones.
    var glass = false

    var background: some View {
        ZStack {
            LinearGradient(colors: [bgTop, bgBottom], startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [glow, .clear], center: .topLeading, startRadius: 0, endRadius: 620)
            RadialGradient(colors: [glow2, .clear], center: .bottomTrailing, startRadius: 0, endRadius: 560)
        }
    }

    static let all: [Theme] = [midnight, oled, aurora, sunset, ocean, forest, neon, glass, daylight]

    static let midnight = Theme(id: "midnight", name: "Midnight", scheme: .dark,
                                bgTop: Color(hex: 0x0B0C16), bgBottom: Color(hex: 0x030305),
                                glow: Color(hex: 0x2A3170).opacity(0.75), glow2: Color(hex: 0x6B5CFF).opacity(0.12),
                                tile: Color(white: 0.11), tileStroke: .white.opacity(0.06),
                                accent: Color(hex: 0x8FA2FF))

    static let oled = Theme(id: "oled", name: "OLED Black", scheme: .dark,
                            bgTop: .black, bgBottom: .black, glow: .clear, glow2: .clear,
                            tile: Color(white: 0.06), tileStroke: .white.opacity(0.09),
                            accent: .orange)

    static let aurora = Theme(id: "aurora", name: "Aurora", scheme: .dark,
                              bgTop: Color(hex: 0x05111A), bgBottom: Color(hex: 0x02040A),
                              glow: Color(hex: 0x13C2A3).opacity(0.45), glow2: Color(hex: 0x8A4DFF).opacity(0.35),
                              tile: Color(hex: 0x0E1A22), tileStroke: Color(hex: 0x13C2A3).opacity(0.22),
                              accent: Color(hex: 0x3FE0C0))

    static let sunset = Theme(id: "sunset", name: "Sunset", scheme: .dark,
                              bgTop: Color(hex: 0x1A0B12), bgBottom: Color(hex: 0x07040A),
                              glow: Color(hex: 0xFF6A3D).opacity(0.45), glow2: Color(hex: 0xFF2D78).opacity(0.3),
                              tile: Color(hex: 0x22141A), tileStroke: Color(hex: 0xFF8A4D).opacity(0.2),
                              accent: Color(hex: 0xFF8A4D))

    static let ocean = Theme(id: "ocean", name: "Ocean", scheme: .dark,
                             bgTop: Color(hex: 0x041526), bgBottom: Color(hex: 0x01060D),
                             glow: Color(hex: 0x1E6BFF).opacity(0.5), glow2: Color(hex: 0x00C2FF).opacity(0.22),
                             tile: Color(hex: 0x0B1B2B), tileStroke: Color(hex: 0x3AA0FF).opacity(0.2),
                             accent: Color(hex: 0x4CC3FF))

    static let forest = Theme(id: "forest", name: "Forest", scheme: .dark,
                              bgTop: Color(hex: 0x07140D), bgBottom: Color(hex: 0x020604),
                              glow: Color(hex: 0x2FBF71).opacity(0.4), glow2: Color(hex: 0xC9E265).opacity(0.14),
                              tile: Color(hex: 0x0F1D15), tileStroke: Color(hex: 0x2FBF71).opacity(0.2),
                              accent: Color(hex: 0x5BE08F))

    static let neon = Theme(id: "neon", name: "Neon", scheme: .dark,
                            bgTop: Color(hex: 0x05020A), bgBottom: .black,
                            glow: Color(hex: 0xFF2BD6).opacity(0.4), glow2: Color(hex: 0x00E5FF).opacity(0.35),
                            tile: Color(hex: 0x0E0A16), tileStroke: Color(hex: 0xFF2BD6).opacity(0.5),
                            accent: Color(hex: 0xFF4FE0))

    static let glass = Theme(id: "glass", name: "Glass", scheme: .dark,
                             bgTop: Color(hex: 0x3B1D8F), bgBottom: Color(hex: 0x0B1F5C),
                             glow: Color(hex: 0xFF4F9A).opacity(0.75), glow2: Color(hex: 0x00D1FF).opacity(0.6),
                             tile: .white.opacity(0.08), tileStroke: .white.opacity(0.22),
                             accent: .white, glass: true)

    static let daylight = Theme(id: "daylight", name: "Daylight", scheme: .light,
                                bgTop: Color(hex: 0xF5F6FB), bgBottom: Color(hex: 0xE7E9F2),
                                glow: Color(hex: 0xC5CEFF).opacity(0.9), glow2: Color(hex: 0xFFD9C2).opacity(0.6),
                                tile: .white, tileStroke: .black.opacity(0.06),
                                accent: Color(hex: 0x3B5BFF))

    static func with(id: String) -> Theme { all.first { $0.id == id } ?? midnight }
}

/// The selected theme. Saved in the shared App Group so widgets follow it too.
@Observable
final class ThemeStore {
    static let shared = ThemeStore()

    private(set) var current: Theme = Theme.with(id: SharedStore.defaults.string(forKey: "theme") ?? "midnight")

    func select(_ theme: Theme) {
        current = theme
        SharedStore.defaults.set(theme.id, forKey: "theme")
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }

    static var saved: Theme { Theme.with(id: SharedStore.defaults.string(forKey: "theme") ?? "midnight") }
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}
