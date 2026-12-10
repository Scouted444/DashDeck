import CoreLocation
import Observation

@Observable
final class LocationService: NSObject, CLLocationManagerDelegate {
    static let shared = LocationService()

    @ObservationIgnored private let manager = CLLocationManager()
    @ObservationIgnored private var lastTripPoint: CLLocation?
    @ObservationIgnored private var started = false

    var location: CLLocation?
    var heading: CLHeading?
    var authorization: CLAuthorizationStatus = .notDetermined
    var maxSpeedMPS: Double = 0
    var tripMeters: Double = 0

    var hasFix: Bool { (location?.horizontalAccuracy ?? -1) >= 0 }
    var speedMPS: Double { max(0, location?.speed ?? 0) }

    /// Compass heading in degrees; falls back to GPS course when moving.
    var headingDegrees: Double? {
        if let h = heading {
            return h.trueHeading >= 0 ? h.trueHeading : h.magneticHeading
        }
        if let c = location?.course, c >= 0 { return c }
        return nil
    }

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        manager.activityType = .automotiveNavigation
        #if !targetEnvironment(macCatalyst)
        manager.headingFilter = 2
        #endif
        authorization = manager.authorizationStatus
    }

    func start() {
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
            return // resumes in locationManagerDidChangeAuthorization
        }
        guard !started else { return }
        started = true
        manager.startUpdatingLocation()
        #if !targetEnvironment(macCatalyst)
        if CLLocationManager.headingAvailable() { manager.startUpdatingHeading() }
        #endif
    }

    func resetTrip() {
        tripMeters = 0
        maxSpeedMPS = 0
        lastTripPoint = nil
    }

    // MARK: CLLocationManagerDelegate

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        for l in locations where l.horizontalAccuracy >= 0 && l.horizontalAccuracy < 50 {
            if let last = lastTripPoint {
                let d = l.distance(from: last)
                if d > 3 && l.speed > 0.5 { tripMeters += d }
            }
            lastTripPoint = l
            if l.speed > maxSpeedMPS { maxSpeedMPS = l.speed }
        }
        if let l = locations.last {
            location = l
            SharedStore.saveLocation(l.coordinate)
        }
    }

    #if !targetEnvironment(macCatalyst)
    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        heading = newHeading
    }
    #endif

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorization = manager.authorizationStatus
        if authorization == .authorizedWhenInUse || authorization == .authorizedAlways {
            start()
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Ignore transient errors; CoreLocation keeps trying.
    }
}
