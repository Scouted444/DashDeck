import SwiftUI
import CoreLocation

// MARK: - Speed

struct SpeedTile: View {
    private let location = LocationService.shared
    @AppStorage("useMPH", store: SharedStore.defaults) private var useMPH = true

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Spacer(minLength: 0)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(Int(Units.speed(location.speedMPS, mph: useMPH).rounded()))")
                    .font(.system(size: 58, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .animation(.snappy, value: Int(location.speedMPS))
                Text(useMPH ? "mph" : "km/h").font(.headline).foregroundStyle(.secondary)
            }
            Text(location.hasFix ? "Trip \(Units.distance(location.tripMeters, mph: useMPH))" : "Waiting for GPS…")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SpeedFullView: View {
    private let location = LocationService.shared
    @AppStorage("useMPH", store: SharedStore.defaults) private var useMPH = true

    private var maxDial: Double { useMPH ? 120 : 200 }

    var body: some View {
        let speed = Units.speed(location.speedMPS, mph: useMPH)
        VStack(spacing: 28) {
            ZStack {
                Circle()
                    .trim(from: 0.125, to: 0.875)
                    .stroke(.white.opacity(0.1), style: StrokeStyle(lineWidth: 22, lineCap: .round))
                    .rotationEffect(.degrees(90))
                Circle()
                    .trim(from: 0.125, to: 0.125 + 0.75 * min(speed / maxDial, 1))
                    .stroke(AngularGradient(colors: [.green, .yellow, .red], center: .center,
                                            startAngle: .degrees(0), endAngle: .degrees(270)),
                            style: StrokeStyle(lineWidth: 22, lineCap: .round))
                    .rotationEffect(.degrees(90))
                    .animation(.easeOut(duration: 0.5), value: speed)
                VStack(spacing: 0) {
                    Text("\(Int(speed.rounded()))")
                        .font(.system(size: 96, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                    Text(useMPH ? "mph" : "km/h").font(.title3).foregroundStyle(.secondary)
                }
            }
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
        .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - Compass

struct CompassTile: View {
    private let location = LocationService.shared

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Spacer(minLength: 0)
                if let h = location.headingDegrees {
                    Text(Units.cardinal(h)).font(.system(size: 50, weight: .bold, design: .rounded))
                    Text("\(Int(h))°").font(.subheadline).foregroundStyle(.secondary).monospacedDigit()
                } else {
                    Text("—").font(.system(size: 50, weight: .bold, design: .rounded))
                    Text("No heading yet").font(.subheadline).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "location.north.fill")
                .font(.system(size: 34))
                .foregroundStyle(.indigo)
                .rotationEffect(.degrees(-(location.headingDegrees ?? 0)))
                .animation(.easeOut(duration: 0.3), value: location.headingDegrees ?? 0)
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

            ZStack {
                Circle().fill(.white.opacity(0.06))
                ForEach(0..<72, id: \.self) { i in
                    Rectangle()
                        .fill(.white.opacity(i % 6 == 0 ? 0.9 : 0.3))
                        .frame(width: i % 6 == 0 ? 3 : 1.5, height: i % 6 == 0 ? 18 : 10)
                        .offset(y: -140)
                        .rotationEffect(.degrees(Double(i) * 5))
                }
                ForEach(Array(["N", "E", "S", "W"].enumerated()), id: \.offset) { idx, letter in
                    Text(letter)
                        .font(.title.bold())
                        .foregroundStyle(letter == "N" ? .red : .white)
                        .rotationEffect(.degrees(heading - Double(idx) * 90)) // keep upright
                        .offset(y: -105)
                        .rotationEffect(.degrees(Double(idx) * 90))
                }
            }
            .frame(width: 300, height: 300)
            .rotationEffect(.degrees(-heading))
            .animation(.easeOut(duration: 0.3), value: heading)
            .overlay(alignment: .top) {
                Image(systemName: "triangle.fill").foregroundStyle(.orange).rotationEffect(.degrees(180)).offset(y: -16)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(DashBackground())
    }
}
