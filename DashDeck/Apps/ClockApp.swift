import SwiftUI

struct ClockTile: View {
    var size: TileSize = .small
    @AppStorage("use24h", store: SharedStore.defaults) private var use24h = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            switch size {
            case .small:
                digital(ctx.date, fontSize: 42)
            case .wide:
                HStack(alignment: .bottom) {
                    digital(ctx.date, fontSize: 56)
                    Spacer(minLength: 8)
                    AnalogClock(date: ctx.date).frame(width: 84, height: 84)
                }
            case .large:
                VStack(spacing: 10) {
                    AnalogClock(date: ctx.date)
                        .aspectRatio(1, contentMode: .fit)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    digital(ctx.date, fontSize: 40)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private func digital(_ d: Date, fontSize: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(Fmt.time(d, use24h: use24h, seconds: false))
                    .font(.system(size: fontSize, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                if !use24h {
                    Text(Fmt.amPM(d)).font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                }
            }
            Text(d, format: .dateTime.weekday(.wide).month(.abbreviated).day())
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }
}

struct ClockFullView: View {
    @AppStorage("use24h", store: SharedStore.defaults) private var use24h = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            ViewThatFits {
                // Landscape (phone on a dash mount)
                HStack(spacing: 40) {
                    AnalogClock(date: ctx.date).frame(width: 260, height: 260)
                    digital(ctx.date)
                }
                // Portrait
                VStack(spacing: 30) {
                    AnalogClock(date: ctx.date).frame(width: 280, height: 280)
                    digital(ctx.date)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(DashBackground())
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(use24h ? "12h" : "24h") { use24h.toggle() }
            }
        }
    }

    private func digital(_ d: Date) -> some View {
        VStack(spacing: 6) {
            Text(Fmt.time(d, use24h: use24h, seconds: true) + (use24h ? "" : " " + Fmt.amPM(d)))
                .font(.system(size: 54, weight: .semibold, design: .rounded))
                .monospacedDigit()
            Text(d, format: .dateTime.weekday(.wide).month(.wide).day().year())
                .font(.title3)
                .foregroundStyle(.secondary)
        }
    }
}

struct AnalogClock: View {
    let date: Date
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let ink: Color = scheme == .dark ? .white : .black
        Canvas { ctx, size in
            let r = min(size.width, size.height) / 2
            let c = CGPoint(x: size.width / 2, y: size.height / 2)

            ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                     with: .color(ink.opacity(0.06)))

            for i in 0..<60 {
                let a = Double(i) / 60 * 2 * .pi
                let major = i % 5 == 0
                var p = Path()
                p.move(to: point(c, a, r * (major ? 0.84 : 0.92)))
                p.addLine(to: point(c, a, r * 0.97))
                ctx.stroke(p, with: .color(ink.opacity(major ? 0.9 : 0.3)), lineWidth: major ? 3 : 1)
            }

            let comps = Calendar.current.dateComponents([.hour, .minute, .second], from: date)
            let s = Double(comps.second ?? 0)
            let m = Double(comps.minute ?? 0) + s / 60
            let h = Double((comps.hour ?? 0) % 12) + m / 60

            let hands: [(Double, Double, Double, Color)] = [
                (h / 12, 0.5, 7, ink),
                (m / 60, 0.75, 4.5, ink),
                (s / 60, 0.86, 1.8, .orange)
            ]
            for (frac, len, width, color) in hands {
                var p = Path()
                p.move(to: c)
                p.addLine(to: point(c, frac * 2 * .pi, r * len))
                ctx.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
            }
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - 6, y: c.y - 6, width: 12, height: 12)), with: .color(.orange))
        }
    }

    private func point(_ c: CGPoint, _ angle: Double, _ length: Double) -> CGPoint {
        CGPoint(x: c.x + sin(angle) * length, y: c.y - cos(angle) * length)
    }
}
