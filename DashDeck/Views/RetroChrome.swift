import SwiftUI

/// Era-accurate window title bars drawn on tiles for the retro themes.
struct RetroTitleBar: View {
    let kind: DashAppKind
    let theme: Theme

    var body: some View {
        switch theme.chrome {
        case .none:
            EmptyView()

        case .win95:
            HStack(spacing: 4) {
                Image(systemName: kind.symbol).font(.system(size: 10, weight: .bold))
                Text(kind.title).font(.system(size: 12, weight: .bold))
                Spacer(minLength: 0)
                Win95Button(symbol: "minus")
                Win95Button(symbol: "xmark")
            }
            .foregroundStyle(.white)
            .padding(.leading, 5).padding(.trailing, 3)
            .frame(height: 20)
            .background(LinearGradient(colors: [Color(hex: 0x000080), Color(hex: 0x1084D0)], startPoint: .leading, endPoint: .trailing))

        case .xp:
            HStack(spacing: 6) {
                Image(systemName: kind.symbol).font(.system(size: 11, weight: .bold))
                Text(kind.title).font(.system(size: 13, weight: .bold))
                    .shadow(color: .black.opacity(0.5), radius: 0, x: 1, y: 1)
                Spacer(minLength: 0)
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .black))
                    .frame(width: 20, height: 18)
                    .background(LinearGradient(colors: [Color(hex: 0xE87C6A), Color(hex: 0xC4331B)], startPoint: .top, endPoint: .bottom),
                                in: RoundedRectangle(cornerRadius: 3))
                    .overlay(RoundedRectangle(cornerRadius: 3).stroke(.white, lineWidth: 1))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 7)
            .frame(height: 26)
            .background(LinearGradient(colors: [Color(hex: 0x3D95FF), Color(hex: 0x0A5FEA), Color(hex: 0x0846C4)],
                                       startPoint: .top, endPoint: .bottom))

        case .win7:
            HStack(spacing: 6) {
                Image(systemName: kind.symbol).font(.system(size: 11, weight: .semibold))
                Text(kind.title).font(.system(size: 12, weight: .regular))
                    .shadow(color: .white.opacity(0.6), radius: 6)
                Spacer(minLength: 0)
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 34, height: 17)
                    .background(LinearGradient(colors: [Color(hex: 0xE8A093), Color(hex: 0xC6402B), Color(hex: 0xD86A52)],
                                               startPoint: .top, endPoint: .bottom), in: RoundedRectangle(cornerRadius: 3))
            }
            .foregroundStyle(.white.opacity(0.95))
            .padding(.horizontal, 8)
            .frame(height: 26)
            .background(LinearGradient(colors: [.white.opacity(0.32), .white.opacity(0.08)], startPoint: .top, endPoint: .bottom))

        case .aqua:
            ZStack {
                HStack(spacing: 6) {
                    AquaLight(color: Color(hex: 0xFF5F57))
                    AquaLight(color: Color(hex: 0xFEBC2E))
                    AquaLight(color: Color(hex: 0x28C840))
                    Spacer(minLength: 0)
                }
                Text(kind.title).font(.system(size: 12, weight: .semibold)).foregroundStyle(.black.opacity(0.75))
            }
            .padding(.horizontal, 8)
            .frame(height: 22)
            .background(
                ZStack {
                    LinearGradient(colors: [Color(hex: 0xF2F2F2), Color(hex: 0xC9C9C9)], startPoint: .top, endPoint: .bottom)
                    Pinstripes(opacity: 0.08)
                }
            )

        case .platinum:
            HStack(spacing: 5) {
                PlatinumBox()
                Stripes()
                Text(kind.title).font(.system(size: 12, weight: .bold)).foregroundStyle(.black)
                    .padding(.horizontal, 6).background(Color(hex: 0xDDDDDD))
                Stripes()
                PlatinumBox()
            }
            .padding(.horizontal, 5)
            .frame(height: 20)
            .background(Color(hex: 0xDDDDDD))

        case .terminal:
            HStack {
                Text("> \(kind.title.lowercased())_").font(.system(size: 12, weight: .semibold, design: .monospaced))
                Spacer(minLength: 0)
                Text("[x]").font(.system(size: 11, design: .monospaced)).opacity(0.7)
            }
            .foregroundStyle(theme.accent)
            .padding(.horizontal, 10)
            .frame(height: 24)
            .overlay(alignment: .bottom) { Rectangle().fill(theme.accent.opacity(0.5)).frame(height: 1) }

        case .fluent:
            HStack(spacing: 14) {
                Image(systemName: kind.symbol).font(.system(size: 11)).foregroundStyle(kind.tint)
                Text(kind.title).font(.system(size: 12))
                Spacer(minLength: 0)
                Image(systemName: "minus")
                Image(systemName: "square")
                Image(systemName: "xmark")
            }
            .font(.system(size: 10))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 10)
            .frame(height: 28)
        }
    }
}

/// Raised 3-D edge (Windows 95 / Mac OS 8 style).
struct BevelEdge: View {
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack {
                Path { p in p.move(to: CGPoint(x: 1, y: h - 1)); p.addLine(to: CGPoint(x: 1, y: 1)); p.addLine(to: CGPoint(x: w - 1, y: 1)) }
                    .stroke(Color.white, lineWidth: 2)
                Path { p in p.move(to: CGPoint(x: w - 1, y: 1)); p.addLine(to: CGPoint(x: w - 1, y: h - 1)); p.addLine(to: CGPoint(x: 1, y: h - 1)) }
                    .stroke(Color(hex: 0x808080), lineWidth: 2)
                Rectangle().stroke(Color.black, lineWidth: 1)
            }
        }
        .allowsHitTesting(false)
    }
}

/// Shiny highlight across the top half (Aqua, Aero, Frutiger).
struct GlossHighlight: View {
    let radius: CGFloat
    var body: some View {
        GeometryReader { g in
            LinearGradient(colors: [.white.opacity(0.45), .white.opacity(0.08)], startPoint: .top, endPoint: .bottom)
                .frame(height: g.size.height * 0.45)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: radius, bottomLeadingRadius: radius * 2,
                                                  bottomTrailingRadius: radius * 2, topTrailingRadius: radius))
                .padding(2)
        }
        .allowsHitTesting(false)
    }
}

struct Pinstripes: View {
    var opacity: Double = 0.06
    var body: some View {
        Canvas { ctx, size in
            var y: CGFloat = 0
            while y < size.height {
                ctx.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 1)), with: .color(.black.opacity(opacity)))
                y += 3
            }
        }
        .allowsHitTesting(false)
    }
}

private struct Win95Button: View {
    let symbol: String
    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 7, weight: .black))
            .foregroundStyle(.black)
            .frame(width: 15, height: 13)
            .background(Color(hex: 0xC0C0C0))
            .overlay(BevelEdge())
    }
}

private struct AquaLight: View {
    let color: Color
    var body: some View {
        Circle()
            .fill(RadialGradient(colors: [color.opacity(0.6), color], center: UnitPoint(x: 0.5, y: 0.3), startRadius: 0, endRadius: 7))
            .overlay(Circle().stroke(.black.opacity(0.25), lineWidth: 0.5))
            .overlay(alignment: .top) { Capsule().fill(.white.opacity(0.7)).frame(width: 6, height: 3).padding(.top, 1.5) }
            .frame(width: 12, height: 12)
    }
}

private struct PlatinumBox: View {
    var body: some View {
        Rectangle().fill(Color(hex: 0xDDDDDD)).frame(width: 11, height: 11).overlay(BevelEdge())
    }
}

private struct Stripes: View {
    var body: some View {
        VStack(spacing: 1) {
            ForEach(0..<6, id: \.self) { _ in Rectangle().fill(Color(hex: 0x888888)).frame(height: 1) }
        }
        .frame(maxWidth: .infinity)
    }
}

extension Theme {
    /// Title-bar color used in small previews.
    var chromeFill: AnyShapeStyle {
        switch chrome {
        case .none: return AnyShapeStyle(Color.clear)
        case .win95: return AnyShapeStyle(LinearGradient(colors: [Color(hex: 0x000080), Color(hex: 0x1084D0)], startPoint: .leading, endPoint: .trailing))
        case .xp: return AnyShapeStyle(LinearGradient(colors: [Color(hex: 0x3D95FF), Color(hex: 0x0846C4)], startPoint: .top, endPoint: .bottom))
        case .win7: return AnyShapeStyle(Color.white.opacity(0.3))
        case .aqua: return AnyShapeStyle(LinearGradient(colors: [Color(hex: 0xF2F2F2), Color(hex: 0xC9C9C9)], startPoint: .top, endPoint: .bottom))
        case .platinum: return AnyShapeStyle(Color(hex: 0xBBBBBB))
        case .terminal: return AnyShapeStyle(accent.opacity(0.5))
        case .fluent: return AnyShapeStyle(Color.white.opacity(0.08))
        }
    }
}
