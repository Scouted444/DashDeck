import SwiftUI
import CoreLocation

// MARK: - Speed

struct SpeedTile: View {
    var size: TileSize = .small
    private let location = LocationService.shared
    @AppStorage("useMPH", store: SharedStore.defaults) private var useMPH = true

    var body: some View {
        let speed = Units.speed(location.speedMPS, mph: useMPH)
        switch size {
        case .small:
            number(speed, fontSize: 54)
        case .wide:
            HStack(alignment: .bottom) {
                number(speed, fontSize: 60)
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    stat("MAX", Units.speedString(location.maxSpeedMPS, mph: useMPH))
                    stat("TRIP", Units.distance(location.tripMeters, mph: useMPH))
                }
            }
        case .large:
            VStack(spacing: 8) {
                SpeedGauge(speed: speed, maxValue: useMPH ? 120 : 200, unit: useMPH ? "mph" : "km/h", lineWidth: 16)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                HStack {
                    stat("MAX", Units.speedString(location.maxSpeedMPS, mph: useMPH))
                    Spacer()
                    stat("TRIP", Units.distance(location.tripMeters, mph: useMPH))
                }
            }
        }
    }

    private func number(_ speed: Double, fontSize: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(Int(speed.rounded()))")
                    .font(.system(size: fontSize, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .animation(.snappy, value: Int(speed))
                Text(useMPH ? "mph" : "km/h").font(.headline).foregroundStyle(.secondary)
            }
            if !location.hasFix {
                Text("Waiting for GPS…").font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(alignment: .trailing, spacing: 0) {
            Text(title).font(.caption2.weight(.bold)).foregroundStyle(.secondary)
            Text(value).font(.subheadline.weight(.semibold)).monospacedDigit()
        }
    }
}

/// Arc gauge used by the large tile and the full Speed app.
struct SpeedGauge: View {
    let speed: Double
    let maxValue: Double
    let unit: String
    var lineWidth: CGFloat = 22

    var body: some View {
        GeometryReader { geo in
            let d = min(geo.size.width, geo.size.height)
            ZStack {
                Circle()
                    .trim(from: 0.125, to: 0.875)
                    .stroke(Color.primary.opacity(0.1), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(90))
                Circle()
                    .trim(from: 0.125, to: 0.125 + 0.75 * min(max(speed, 0) / maxValue, 1))
                    .stroke(AngularGradient(colors: [.green, .yellow, .red], center: .center,
                                            startAngle: .degrees(0), endAngle: .degrees(270)),
                            style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(90))
                    .animation(.easeOut(duration: 0.5), value: speed)
                VStack(spacing: 0) {
                    Text("\(Int(speed.rounded()))")
                        .font(.system(size: d * 0.32, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                    Text(unit).font(.system(size: d * 0.07)).foregroundStyle(.secondary)
                }
            }
            .frame(width: d, height: d)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

struct SpeedFullView: View {
    private let location = LocationService.shared
    @AppStorage("useMPH", store: SharedStore.defaults) private var useMPH = true

    private var maxDial: Double { useMPH ? 120 : 200 }

    var body: some View {
        let speed = Units.speed(location.speedMPS, mph: useMPH)
        VStack(spacing: 28) {
            SpeedGauge(speed: speed, maxValue: maxDial, unit: useMPH ? "mph" : "km/h")
            .frame(width: 300, height: 300)

            HStack(spacing: 14) {
                stat("Max", Units.speedString(location.maxSpeedMPS, mph: useMPH))
                stat("Trip", Units.distance(location.tripMeters, mph: useMPH))
                stat("Altitude", altitude)
            }
            .padding(.horizontal)

            if !location.hasFix {
                Label("Waiting for GPS signal…", systemImage: "location.slash")
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(DashBackground())
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Reset") { location.resetTrip() }
            }
        }
    }

    private var altitude: String {
        guard let l = location.location, l.verticalAccuracy >= 0 else { return "—" }
        return useMPH ? "\(Int(l.altitude * 3.28084)) ft" : "\(Int(l.altitude)) m"
    }

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(spacing: 4) {
            Text(title.uppercased()).font(.caption.weight(.bold)).foregroundStyle(.secondary)
            Text(value).font(.title3.weight(.semibold)).monospacedDigit()
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - Compass

struct CompassTile: View {
    var size: TileSize = .small
    private let location = LocationService.shared

    var body: some View {
        let h = location.headingDegrees
        if size == .large {
            VStack(spacing: 6) {
                CompassDial(heading: h ?? 0)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                Text(h.map { "\(Int($0))° \(Units.cardinal($0))" } ?? "No heading yet")
                    .font(.headline).monospacedDigit()
            }
        } else {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(h.map { Units.cardinal($0) } ?? "—")
                        .font(.system(size: size == .wide ? 56 : 46, weight: .bold, design: .rounded))
                    Text(h.map { "\(Int($0))°" } ?? "No heading")
                        .font(.subheadline).foregroundStyle(.secondary).monospacedDigit()
                }
                Spacer(minLength: 0)
                Image(systemName: "location.north.fill")
                    .font(.system(size: size == .wide ? 44 : 30))
                    .foregroundStyle(.indigo)
                    .rotationEffect(.degrees(-(h ?? 0)))
                    .animation(.easeOut(duration: 0.3), value: h ?? 0)
            }
        }
    }
}

/// Rotating compass rose.
struct CompassDial: View {
    let heading: Double

    var body: some View {
        GeometryReader { geo in
            let d = min(geo.size.width, geo.size.height)
            let r = d / 2
            ZStack {
                Circle().fill(Color.primary.opacity(0.06))
                ForEach(0..<72, id: \.self) { i in
                    Rectangle()
                        .fill(Color.primary.opacity(i % 6 == 0 ? 0.9 : 0.3))
                        .frame(width: i % 6 == 0 ? 2.5 : 1.2, height: i % 6 == 0 ? r * 0.12 : r * 0.07)
                        .offset(y: -r * 0.92)
                        .rotationEffect(.degrees(Double(i) * 5))
                }
                ForEach(Array(["N", "E", "S", "W"].enumerated()), id: \.offset) { idx, letter in
                    Text(letter)
                        .font(.system(size: r * 0.18, weight: .bold))
                        .foregroundStyle(letter == "N" ? Color.red : Color.primary)
                        .rotationEffect(.degrees(heading - Double(idx) * 90)) // keep upright
                        .offset(y: -r * 0.66)
                        .rotationEffect(.degrees(Double(idx) * 90))
                }
            }
            .frame(width: d, height: d)
            .rotationEffect(.degrees(-heading))
            .animation(.easeOut(duration: 0.3), value: heading)
            .overlay(alignment: .top) {
                Image(systemName: "triangle.fill").font(.system(size: r * 0.1)).foregroundStyle(.orange)
                    .rotationEffect(.degrees(180)).offset(y: -r * 0.12)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

struct CompassFullView: View {
    private let location = LocationService.shared

    var body: some View {
        let heading = location.headingDegrees ?? 0
        VStack(spacing: 30) {
            Text(location.headingDegrees == nil ? "—" : "\(Int(heading))° \(Units.cardinal(heading))")
                .font(.system(size: 54, weight: .bold, design: .rounded))
                .monospacedDigit()
            CompassDial(heading: heading)
                .frame(width: 300, height: 300)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(DashBackground())
    }
}
