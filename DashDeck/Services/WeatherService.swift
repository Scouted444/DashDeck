import Foundation
import CoreLocation
import Observation
import WidgetKit

@Observable
final class WeatherService {
    static let shared = WeatherService()

    var current: WeatherNow? = SharedStore.loadWeather()
    var isLoading = false
    var errorMessage: String?

    @ObservationIgnored private var lastFetch: Date?

    @MainActor
    func refresh(for coord: CLLocationCoordinate2D, force: Bool = false) async {
        if !force, let last = lastFetch, Date().timeIntervalSince(last) < 600 { return }
        lastFetch = Date()
        isLoading = true
        defer { isLoading = false }
        do {
            let w = try await WeatherAPI.fetch(coord)
            current = w
            errorMessage = nil
            SharedStore.saveWeather(w)
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            errorMessage = "Couldn't load weather"
        }
    }
}
