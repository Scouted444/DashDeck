import Foundation
import CoreLocation

/// Settings + cached data shared between the app and the widget extension (App Group).
enum SharedStore {
    /// The App Group we were built with. Sideloading tools (AltStore, SideStore, Sideloadly…) often
    /// re-sign the app with a *renamed* group (e.g. with the signer's team ID added), and if we kept
    /// using this exact name the app and its widgets would silently stop sharing data.
    static let builtGroupID = "group.com.scouted444.dashdeck"

    /// The App Group this install actually has, found at launch.
    static let groupID: String = AppGroupResolver.resolve(preferred: builtGroupID)

    /// True when the app and widgets can really share data (the group's container exists).
    static var isGroupWorking: Bool {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID) != nil
    }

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

/// Works out which App Group this install was signed with.
enum AppGroupResolver {
    static func resolve(preferred: String) -> String {
        var candidates: [String] = [preferred]
        // AltStore / SideStore list the groups they assigned in Info.plist.
        if let alt = Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String] { candidates += alt }
        // Every signer embeds a provisioning profile that lists the real groups.
        candidates += groupsFromProvisioningProfile()
        // Prefer groups that look like ours, then anything else that actually works.
        let ours = candidates.filter { $0.hasPrefix(preferred) } + candidates.filter { !$0.hasPrefix(preferred) }
        for g in ours where FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: g) != nil {
            return g
        }
        return preferred
    }

    private static func groupsFromProvisioningProfile() -> [String] {
        // In the app it's next to the binary; in the widget extension it's inside the .appex.
        guard let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
              let data = try? Data(contentsOf: url) else { return [] }
        // The profile is a signed blob with a plain XML plist inside it.
        guard let start = data.range(of: Data("<?xml".utf8)),
              let end = data.range(of: Data("</plist>".utf8), in: start.lowerBound..<data.endIndex) else { return [] }
        let xml = data.subdata(in: start.lowerBound..<end.upperBound)
        guard let plist = try? PropertyListSerialization.propertyList(from: xml, format: nil) as? [String: Any],
              let ents = plist["Entitlements"] as? [String: Any],
              let groups = ents["com.apple.security.application-groups"] as? [String] else { return [] }
        return groups
    }
}
