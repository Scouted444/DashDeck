import Foundation
import CoreLocation

/// Settings + cached data shared between the app and the widget extension (App Group).
enum SharedStore {
    static let groupID = "group.com.scouted444.dashdeck"
    static let defaults: UserDefaults = UserDefaults(suiteName: groupID) ?? .standard

    // MARK: Settings
    static var useMPH: Bool { defaults.object(forKey: "useMPH") as? Bool ?? true }
    static var useFahrenheit: Bool { defaults.object(forKey: "useFahrenheit") as? Bool ?? true }
    static var use24h: Bool { defaults.object(forKey: "use24h") as? Bool ?? false }

    // MARK: Last known location (so widgets can fetch weather)
    static func saveLocation(_ c: CLLocationCoordinate2D) {
        if let old = loadLocation() {
            let a = CLLocation(latitude: old.latitude, longitude: old.longitude)
            let b = CLLocation(latitude: c.latitude, longitude: c.longitude)
            if a.distance(from: b) < 500 { return } // don't hammer UserDefaults
        }
        defaults.set(c.latitude, forKey: "lastLat")
        defaults.set(c.longitude, forKey: "lastLon")
    }

    static func loadLocation() -> CLLocationCoordinate2D? {
        guard defaults.object(forKey: "lastLat") != nil else { return nil }
        return CLLocationCoordinate2D(latitude: defaults.double(forKey: "lastLat"),
                                      longitude: defaults.double(forKey: "lastLon"))
    }

    // MARK: Weather cache
    static func saveWeather(_ w: WeatherNow) {
        if let data = try? JSONEncoder().encode(w) { defaults.set(data, forKey: "weatherCache") }
    }

    static func loadWeather() -> WeatherNow? {
        guard let data = defaults.data(forKey: "weatherCache") else { return nil }
        return try? JSONDecoder().decode(WeatherNow.self, from: data)
    }
}
