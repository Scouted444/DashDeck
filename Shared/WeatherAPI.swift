import Foundation
import CoreLocation

struct WeatherHour: Codable, Equatable, Hashable {
    var time: Date
    var temperatureC: Double
    var code: Int
}

struct WeatherNow: Codable, Equatable {
    var temperatureC: Double
    var code: Int
    var highC: Double
    var lowC: Double
    var windKmh: Double
    var fetched: Date
    var hourly: [WeatherHour]? = nil
}

/// Free weather from Open-Meteo (no API key needed).
enum WeatherAPI {
    private struct Response: Decodable {
        struct Current: Decodable {
            let time: String
            let temperature_2m: Double
            let weather_code: Int
            let wind_speed_10m: Double
        }
        struct Daily: Decodable {
            let temperature_2m_max: [Double]
            let temperature_2m_min: [Double]
        }
        struct Hourly: Decodable {
            let time: [String]
            let temperature_2m: [Double]
            let weather_code: [Int]
        }
        let utc_offset_seconds: Int?
        let current: Current
        let daily: Daily
        let hourly: Hourly?
    }

    static func fetch(_ c: CLLocationCoordinate2D) async throws -> WeatherNow {
        var comps = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        comps.queryItems = [
            URLQueryItem(name: "latitude", value: String(format: "%.4f", c.latitude)),
            URLQueryItem(name: "longitude", value: String(format: "%.4f", c.longitude)),
            URLQueryItem(name: "current", value: "temperature_2m,weather_code,wind_speed_10m"),
            URLQueryItem(name: "daily", value: "temperature_2m_max,temperature_2m_min"),
            URLQueryItem(name: "hourly", value: "temperature_2m,weather_code"),
            URLQueryItem(name: "timezone", value: "auto"),
            URLQueryItem(name: "forecast_days", value: "2")
        ]
        let (data, _) = try await URLSession.shared.data(from: comps.url!)
        let r = try JSONDecoder().decode(Response.self, from: data)
        return WeatherNow(temperatureC: r.current.temperature_2m,
                          code: r.current.weather_code,
                          highC: r.daily.temperature_2m_max.first ?? r.current.temperature_2m,
                          lowC: r.daily.temperature_2m_min.first ?? r.current.temperature_2m,
                          windKmh: r.current.wind_speed_10m,
                          fetched: Date(),
                          hourly: nextHours(r))
    }

    /// The next 6 hours after "now", from the hourly forecast.
    private static func nextHours(_ r: Response) -> [WeatherHour]? {
        guard let h = r.hourly else { return nil }
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd'T'HH:mm"
        f.timeZone = TimeZone(secondsFromGMT: r.utc_offset_seconds ?? 0)
        let currentHourPrefix = String(r.current.time.prefix(13)) // yyyy-MM-ddTHH
        guard let start = h.time.firstIndex(where: { String($0.prefix(13)) > currentHourPrefix }) else { return nil }
        let end = min(start + 6, h.time.count, h.temperature_2m.count, h.weather_code.count)
        guard start < end else { return nil }
        return (start..<end).compactMap { i in
            guard let t = f.date(from: h.time[i]) else { return nil }
            return WeatherHour(time: t, temperatureC: h.temperature_2m[i], code: h.weather_code[i])
        }
    }

    /// WMO weather code → SF Symbol
    static func symbol(for code: Int) -> String {
        switch code {
        case 0: return "sun.max.fill"
        case 1, 2: return "cloud.sun.fill"
        case 3: return "cloud.fill"
        case 45, 48: return "cloud.fog.fill"
        case 51...57: return "cloud.drizzle.fill"
        case 61...67: return "cloud.rain.fill"
        case 71...77, 85, 86: return "cloud.snow.fill"
        case 80...82: return "cloud.heavyrain.fill"
        case 95...99: return "cloud.bolt.rain.fill"
        default: return "cloud.fill"
        }
    }

    static func label(for code: Int) -> String {
        switch code {
        case 0: return "Clear"
        case 1: return "Mostly Clear"
        case 2: return "Partly Cloudy"
        case 3: return "Overcast"
        case 45, 48: return "Fog"
        case 51...57: return "Drizzle"
        case 61...67: return "Rain"
        case 71...77: return "Snow"
        case 80...82: return "Showers"
        case 85, 86: return "Snow Showers"
        case 95...99: return "Thunderstorms"
        default: return "Cloudy"
        }
    }
}
