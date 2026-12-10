import Foundation

enum Units {
    static func speed(_ metersPerSecond: Double, mph: Bool) -> Double {
        let mps = max(0, metersPerSecond)
        return mph ? mps * 2.23694 : mps * 3.6
    }

    static func speedString(_ mps: Double, mph: Bool) -> String {
        "\(Int(speed(mps, mph: mph).rounded())) \(mph ? "mph" : "km/h")"
    }

    static func temp(_ c: Double, fahrenheit: Bool = SharedStore.useFahrenheit) -> String {
        let v = fahrenheit ? c * 9 / 5 + 32 : c
        return "\(Int(v.rounded()))°"
    }

    static func distance(_ meters: Double, mph: Bool) -> String {
        if mph { return String(format: "%.1f mi", meters / 1609.344) }
        return String(format: "%.1f km", meters / 1000)
    }

    static func cardinal(_ degrees: Double) -> String {
        let dirs = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
        let i = Int(((degrees.truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360) + 22.5) / 45) % 8
        return dirs[i]
    }
}

enum Fmt {
    private static let f12 = make("h:mm")
    private static let f12s = make("h:mm:ss")
    private static let f24 = make("HH:mm")
    private static let f24s = make("HH:mm:ss")
    private static let ampm = make("a")

    private static func make(_ format: String) -> DateFormatter {
        let f = DateFormatter()
        f.dateFormat = format
        return f
    }

    static func time(_ d: Date, use24h: Bool, seconds: Bool) -> String {
        switch (use24h, seconds) {
        case (true, true): return f24s.string(from: d)
        case (true, false): return f24.string(from: d)
        case (false, true): return f12s.string(from: d)
        case (false, false): return f12.string(from: d)
        }
    }

    static func amPM(_ d: Date) -> String { ampm.string(from: d) }
}
