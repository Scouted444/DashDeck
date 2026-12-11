import SwiftUI
import UIKit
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

    // Retro / classic styling
    var radius: CGFloat = 26
    var chrome: TileChrome = .none
    var fontDesign: Font.Design = .rounded
    /// Text color for the header (date, greeting) over the background.
    var headerInk: Color? = nil
    /// Text color inside tiles (e.g. green for Terminal). nil = system default.
    var ink: Color? = nil
    var gloss = false
    var bevel = false
    var pattern: BackgroundPattern = .none
    var retro = false
    /// Frutiger Aero glass recipe (from makeaero, MIT).
    var aeroGlass = false
    /// Real Frutiger Aero wallpaper (rendered with makeaero, MIT). Asset base name; "-portrait"/"-landscape" is appended.
    var wallpaper: String? = nil

    var background: some View { ThemeBackdrop(theme: self) }

    static let modern: [Theme] = [midnight, oled, aurora, sunset, ocean, forest, neon, glass, daylight]
    static let classics: [Theme] = [win95, xp, win7, aqua, platinum, frutigerAero, aeroSky, aeroAqua, aeroSunset, aeroNight, fluent, vaporwave, terminal]
    static let all: [Theme] = modern + classics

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

    // MARK: Retro & classic

    static let win95 = Theme(id: "95", name: "95", scheme: .light,
                             bgTop: Color(hex: 0x008080), bgBottom: Color(hex: 0x008080), glow: .clear, glow2: .clear,
                             tile: Color(hex: 0xC0C0C0), tileStroke: .black, accent: Color(hex: 0x000080),
                             radius: 0, chrome: .win95, fontDesign: .default, headerInk: .white, bevel: true, retro: true)

    static let xp = Theme(id: "xp", name: "XP", scheme: .light,
                          bgTop: Color(hex: 0x2F6FD6), bgBottom: Color(hex: 0x8CC5F5),
                          glow: .white.opacity(0.35), glow2: .clear,
                          tile: Color(hex: 0xECE9D8), tileStroke: Color(hex: 0x0054E3).opacity(0.7), accent: Color(hex: 0x0054E3),
                          radius: 8, chrome: .xp, fontDesign: .default, headerInk: .white, pattern: .bliss, retro: true)

    // Colors from 7.css (MIT, Khang Nguyen Duy): window #4580c4, frame #000000b3, body #f0f0f0
    static let win7 = Theme(id: "7", name: "7", scheme: .light,
                            bgTop: Color(hex: 0x0D4A8C), bgBottom: Color(hex: 0x041A3D),
                            glow: Color(hex: 0x3FA7FF).opacity(0.55), glow2: Color(hex: 0x67E0FF).opacity(0.3),
                            tile: Color(hex: 0xF0F0F0), tileStroke: Color.black.opacity(0.7), accent: Color(hex: 0x3A7BD5),
                            radius: 6, chrome: .win7, fontDesign: .default, headerInk: .white, pattern: .aeroStreaks, retro: true)

    static let aqua = Theme(id: "aqua", name: "Aqua", scheme: .light,
                            bgTop: Color(hex: 0x6EA8EA), bgBottom: Color(hex: 0x1F4E9C),
                            glow: .white.opacity(0.5), glow2: Color(hex: 0xA9D8FF).opacity(0.6),
                            tile: Color(hex: 0xF4F4F4), tileStroke: .black.opacity(0.25), accent: Color(hex: 0x2F7CF6),
                            radius: 12, chrome: .aqua, fontDesign: .default, headerInk: .white, gloss: true, retro: true)

    static let platinum = Theme(id: "platinum", name: "Platinum", scheme: .light,
                                bgTop: Color(hex: 0x9999CC), bgBottom: Color(hex: 0x7777AA), glow: .clear, glow2: .clear,
                                tile: Color(hex: 0xDDDDDD), tileStroke: .black, accent: Color(hex: 0x333399),
                                radius: 2, chrome: .platinum, fontDesign: .default, headerInk: .white, bevel: true, pattern: .checker, retro: true)

    static let frutigerAero = Theme(id: "frutiger", name: "Frutiger Aero", scheme: .light,
                                    bgTop: Color(hex: 0x56C2FF), bgBottom: Color(hex: 0xDFF7FF),
                                    glow: .white.opacity(0.7), glow2: Color(hex: 0x7CE06A).opacity(0.75),
                                    tile: .white.opacity(0.35), tileStroke: .black.opacity(0.3), accent: Color(hex: 0x0A84FF), glass: true,
                                    radius: 18, headerInk: Color(hex: 0x0B3D91), retro: true, aeroGlass: true, wallpaper: "aero-meadow")

    static let aeroSky = Theme(id: "aero-sky", name: "Aero Sky", scheme: .light,
                               bgTop: Color(hex: 0x2E8FE0), bgBottom: Color(hex: 0xEEF2F6),
                               glow: .white.opacity(0.5), glow2: .white.opacity(0.4),
                               tile: .white.opacity(0.35), tileStroke: .black.opacity(0.3), accent: Color(hex: 0x0A84FF), glass: true,
                               radius: 18, headerInk: Color(hex: 0x0B3D91), retro: true, aeroGlass: true, wallpaper: "aero-clearsky")

    static let aeroAqua = Theme(id: "aero-aqua", name: "Aero Aqua", scheme: .dark,
                                bgTop: Color(hex: 0x2E9CC4), bgBottom: Color(hex: 0x06303F),
                                glow: Color(hex: 0x9BE8FF).opacity(0.4), glow2: Color(hex: 0x18C0B0).opacity(0.3),
                                tile: .white.opacity(0.18), tileStroke: .white.opacity(0.35), accent: Color(hex: 0x40E0FF), glass: true,
                                radius: 18, headerInk: .white, retro: true, aeroGlass: true, wallpaper: "aero-underwater")

    static let aeroSunset = Theme(id: "aero-sunset", name: "Aero Sunset", scheme: .light,
                                  bgTop: Color(hex: 0xE0602A), bgBottom: Color(hex: 0xF2EEEA),
                                  glow: .white.opacity(0.5), glow2: Color(hex: 0xFFC48A).opacity(0.5),
                                  tile: .white.opacity(0.35), tileStroke: .black.opacity(0.25), accent: Color(hex: 0xE8590C), glass: true,
                                  radius: 18, headerInk: Color(hex: 0x6B2306), retro: true, aeroGlass: true, wallpaper: "aero-sunset")

    static let aeroNight = Theme(id: "aero-night", name: "Aero Night", scheme: .dark,
                                 bgTop: Color(hex: 0x0A0F24), bgBottom: Color(hex: 0x1E2D52),
                                 glow: Color(hex: 0x3BD48A).opacity(0.3), glow2: Color(hex: 0x6A5BFF).opacity(0.3),
                                 tile: .white.opacity(0.14), tileStroke: .white.opacity(0.3), accent: Color(hex: 0x4BE3A0), glass: true,
                                 radius: 18, headerInk: .white, retro: true, aeroGlass: true, wallpaper: "aero-aurora")

    static let fluent = Theme(id: "fluent", name: "Fluent", scheme: .dark,
                              bgTop: Color(hex: 0x1B2033), bgBottom: Color(hex: 0x0C0E16),
                              glow: Color(hex: 0x3A6BFF).opacity(0.4), glow2: Color(hex: 0xB04CFF).opacity(0.28),
                              tile: .white.opacity(0.06), tileStroke: .white.opacity(0.12), accent: Color(hex: 0x4CC2FF), glass: true,
                              radius: 8, chrome: .fluent, fontDesign: .default, pattern: .fluentWaves, retro: true)

    static let vaporwave = Theme(id: "vaporwave", name: "Vaporwave", scheme: .dark,
                                 bgTop: Color(hex: 0x2B0B3F), bgBottom: Color(hex: 0x12041F),
                                 glow: Color(hex: 0xFF4FD8).opacity(0.45), glow2: Color(hex: 0x00F0FF).opacity(0.35),
                                 tile: Color(hex: 0x1C0E2E).opacity(0.85), tileStroke: Color(hex: 0xFF71CE).opacity(0.6), accent: Color(hex: 0xFF71CE),
                                 radius: 4, headerInk: Color(hex: 0xFFB8F0), pattern: .synthGrid, retro: true)

    static let terminal = Theme(id: "terminal", name: "Terminal", scheme: .dark,
                                bgTop: .black, bgBottom: .black, glow: Color(hex: 0x00FF66).opacity(0.07), glow2: .clear,
                                tile: Color(hex: 0x030803), tileStroke: Color(hex: 0x33FF66).opacity(0.55), accent: Color(hex: 0x33FF66),
                                radius: 0, chrome: .terminal, fontDesign: .monospaced, headerInk: Color(hex: 0x33FF66), ink: Color(hex: 0x33FF66),
                                pattern: .scanlines, retro: true)

    static func with(id: String) -> Theme { all.first { $0.id == id } ?? midnight }
}

/// Window decoration drawn on each tile for the retro themes.
enum TileChrome: Equatable {
    case none, win95, xp, win7, aqua, platinum, terminal, fluent
}

enum BackgroundPattern: Equatable {
    case none, bliss, aeroStreaks, bubbles, scanlines, synthGrid, checker, fluentWaves
}

/// The theme's background, including its pattern (Bliss-style hills, Aero streaks, bubbles…).
struct ThemeBackdrop: View {
    let theme: Theme

    var body: some View {
        ZStack {
            LinearGradient(colors: [theme.bgTop, theme.bgBottom], startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [theme.glow, .clear], center: .topLeading, startRadius: 0, endRadius: 620)
            RadialGradient(colors: [theme.glow2, .clear], center: .bottomTrailing, startRadius: 0, endRadius: 560)
            pattern
            if let custom = WallpaperStore.shared.image {
                CustomWallpaper(image: custom)
            } else if let name = theme.wallpaper {
                AeroWallpaper(name: name)
            }
        }
    }

    @ViewBuilder private var pattern: some View {
        switch theme.pattern {
        case .none:
            EmptyView()
        case .bliss:
            GeometryReader { g in
                let w = g.size.width, h = g.size.height
                ZStack {
                    // Soft clouds
                    ForEach(0..<5, id: \.self) { i in
                        Ellipse().fill(.white.opacity(0.55))
                            .frame(width: w * 0.35, height: h * 0.06)
                            .blur(radius: 18)
                            .position(x: w * [0.15, 0.55, 0.85, 0.35, 0.7][i], y: h * [0.12, 0.08, 0.2, 0.28, 0.33][i])
                    }
                    // Rolling green hill
                    Ellipse()
                        .fill(LinearGradient(colors: [Color(hex: 0x8FD14F), Color(hex: 0x3E8E1F), Color(hex: 0x2C6E12)],
                                             startPoint: .top, endPoint: .bottom))
                        .frame(width: w * 2.2, height: h * 0.9)
                        .position(x: w * 0.4, y: h * 1.12)
                }
            }
        case .aeroStreaks:
            GeometryReader { g in
                ZStack {
                    ForEach(0..<6, id: \.self) { i in
                        Capsule()
                            .fill(LinearGradient(colors: [.clear, .white.opacity(0.16), .clear], startPoint: .leading, endPoint: .trailing))
                            .frame(width: g.size.width * 1.4, height: CGFloat(30 + i * 14))
                            .rotationEffect(.degrees(-28 + Double(i) * 3))
                            .offset(y: CGFloat(i) * g.size.height * 0.12 - g.size.height * 0.25)
                            .blur(radius: 6)
                    }
                }
                .frame(width: g.size.width, height: g.size.height)
            }
            .clipped()
        case .bubbles:
            Canvas { ctx, size in
                let bubbles: [(CGFloat, CGFloat, CGFloat)] = [(0.12, 0.2, 60), (0.82, 0.12, 90), (0.7, 0.55, 46), (0.2, 0.7, 110),
                                                             (0.5, 0.35, 34), (0.92, 0.82, 70), (0.38, 0.9, 52), (0.6, 0.18, 28)]
                for (x, y, r) in bubbles {
                    let c = CGPoint(x: x * size.width, y: y * size.height)
                    let rect = CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)
                    ctx.fill(Path(ellipseIn: rect), with: .radialGradient(Gradient(colors: [.white.opacity(0.05), .white.opacity(0.3)]),
                                                                          center: c, startRadius: 0, endRadius: r))
                    ctx.stroke(Path(ellipseIn: rect), with: .color(.white.opacity(0.7)), lineWidth: 1.5)
                    let shine = CGRect(x: c.x - r * 0.55, y: c.y - r * 0.7, width: r * 0.6, height: r * 0.35)
                    ctx.fill(Path(ellipseIn: shine), with: .color(.white.opacity(0.75)))
                }
            }
        case .scanlines:
            Canvas { ctx, size in
                var y: CGFloat = 0
                while y < size.height {
                    ctx.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 1)), with: .color(.black.opacity(0.35)))
                    y += 3
                }
            }
        case .synthGrid:
            Canvas { ctx, size in
                let horizon = size.height * 0.62
                // Sunset sun
                let sunR = min(size.width, size.height) * 0.22
                let sun = CGRect(x: size.width / 2 - sunR, y: horizon - sunR * 1.6, width: sunR * 2, height: sunR * 2)
                ctx.fill(Path(ellipseIn: sun), with: .linearGradient(Gradient(colors: [Color(hex: 0xFFE66D), Color(hex: 0xFF3CAC)]),
                                                                    startPoint: CGPoint(x: sun.midX, y: sun.minY), endPoint: CGPoint(x: sun.midX, y: sun.maxY)))
                ctx.fill(Path(CGRect(x: 0, y: horizon, width: size.width, height: size.height - horizon)), with: .color(Color(hex: 0x12041F)))
                // Perspective grid
                let line = Color(hex: 0xFF71CE).opacity(0.7)
                for i in 0...14 {
                    let t = CGFloat(i) / 14
                    let y = horizon + (size.height - horizon) * t * t
                    ctx.stroke(Path { p in p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: size.width, y: y)) }, with: .color(line), lineWidth: 1)
                }
                for i in -12...12 {
                    let x = size.width / 2 + CGFloat(i) * size.width / 10
                    ctx.stroke(Path { p in p.move(to: CGPoint(x: size.width / 2 + CGFloat(i) * 6, y: horizon)); p.addLine(to: CGPoint(x: x * 1, y: size.height)) },
                               with: .color(line), lineWidth: 1)
                }
            }
        case .checker:
            Canvas { ctx, size in
                let s: CGFloat = 4
                var y: CGFloat = 0
                var row = 0
                while y < size.height {
                    var x: CGFloat = row % 2 == 0 ? 0 : s
                    while x < size.width {
                        ctx.fill(Path(CGRect(x: x, y: y, width: s, height: s)), with: .color(.black.opacity(0.08)))
                        x += s * 2
                    }
                    y += s; row += 1
                }
            }
        case .fluentWaves:
            GeometryReader { g in
                ZStack {
                    Ellipse().fill(Color(hex: 0x3A6BFF).opacity(0.35)).frame(width: g.size.width * 1.2, height: g.size.height * 0.5)
                        .rotationEffect(.degrees(-18)).offset(x: g.size.width * 0.25, y: g.size.height * 0.2).blur(radius: 60)
                    Ellipse().fill(Color(hex: 0xB04CFF).opacity(0.28)).frame(width: g.size.width, height: g.size.height * 0.35)
                        .rotationEffect(.degrees(14)).offset(x: -g.size.width * 0.2, y: g.size.height * 0.35).blur(radius: 60)
                }
                .frame(width: g.size.width, height: g.size.height)
            }
        }
    }
}

extension Font {
    /// Font in the current theme's style (rounded, classic, or monospaced).
    static func dash(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: ThemeStore.shared.current.fontDesign)
    }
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

/// Draws a bundled Frutiger Aero wallpaper, picking the portrait or landscape render to fit.
/// Falls back to the theme gradient if the image isn't in this bundle (e.g. widgets).
struct AeroWallpaper: View {
    let name: String
    var body: some View {
        GeometryReader { g in
            let file = name + (g.size.height > g.size.width ? "-portrait" : "-landscape")
            if UIImage(named: file) != nil {
                Image(file)
                    .resizable()
                    .scaledToFill()
                    .frame(width: g.size.width, height: g.size.height)
                    .clipped()
            }
        }
    }
}
