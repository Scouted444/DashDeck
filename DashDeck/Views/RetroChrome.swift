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
            // 98.css (MIT, Jordan Scales): navy→blue gradient, gray beveled buttons with pixel glyphs
            HStack(spacing: 2) {
                Image(systemName: kind.symbol).font(.system(size: 10, weight: .bold)).padding(.trailing, 2)
                Text(kind.title).font(.system(size: 12, weight: .bold))
                Spacer(minLength: 0)
                Win98TitleButton(glyph: "w98-minimize")
                Win98TitleButton(glyph: "w98-maximize")
                Win98TitleButton(glyph: "w98-close").padding(.leading, 2)
            }
            .foregroundStyle(.white)
            .padding(.leading, 4).padding(.trailing, 2)
            .frame(height: 20)
            .background(LinearGradient(colors: [Color(hex: 0x000080), Color(hex: 0x1084D0)], startPoint: .leading, endPoint: .trailing))

        case .xp:
            // XP.css (MIT, Adam Hammad & Jordan Scales): 8-stop Luna title gradient, Trebuchet MS, pixel buttons
            HStack(spacing: 2) {
                Image(systemName: kind.symbol).font(.system(size: 11, weight: .bold)).padding(.trailing, 3)
                Text(kind.title)
                    .font(.custom("TrebuchetMS-Bold", size: 13).weight(.bold))
                    .shadow(color: Color(hex: 0x0F1089), radius: 0, x: 1, y: 1)
                Spacer(minLength: 0)
                PixelImage(name: "xp-minimize", size: 19)
                PixelImage(name: "xp-maximize", size: 19)
                PixelImage(name: "xp-close", size: 19)
            }
            .foregroundStyle(.white)
            .padding(.leading, 6).padding(.trailing, 4)
            .frame(height: 26)
            .background(
                LinearGradient(stops: [
                    .init(color: Color(hex: 0x0997FF), location: 0), .init(color: Color(hex: 0x0053EE), location: 0.08),
                    .init(color: Color(hex: 0x0050EE), location: 0.40), .init(color: Color(hex: 0x0066FF), location: 0.88),
                    .init(color: Color(hex: 0x0066FF), location: 0.93), .init(color: Color(hex: 0x005BFF), location: 0.95),
                    .init(color: Color(hex: 0x003DD7), location: 0.96), .init(color: Color(hex: 0x003DD7), location: 1)
                ], startPoint: .top, endPoint: .bottom)
            )
            .clipShape(UnevenRoundedRectangle(topLeadingRadius: 8, topTrailingRadius: 7))

        case .win7:
            // 7.css (MIT, Khang Nguyen Duy): black title with white glow on the glass frame, glossy caption buttons
            HStack(spacing: 6) {
                Image(systemName: kind.symbol).font(.system(size: 11, weight: .semibold)).foregroundStyle(.black.opacity(0.75))
                Text(kind.title).font(.system(size: 12))
                    .foregroundStyle(.black)
                    .shadow(color: .white, radius: 4).shadow(color: .white, radius: 6)
                Spacer(minLength: 0)
                HStack(spacing: 0) {
                    Win7Caption(symbol: "minus")
                    Win7Caption(symbol: "square")
                    Win7Caption(symbol: "xmark", close: true)
                }
                .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 5, bottomTrailingRadius: 5))
                .overlay(UnevenRoundedRectangle(bottomLeadingRadius: 5, bottomTrailingRadius: 5).stroke(Color.black.opacity(0.3), lineWidth: 1))
                .offset(y: -3)
            }
            .padding(.horizontal, 2)
            .frame(height: 24)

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

/// Raised 3-D edge, using 98.css's four-color window border (MIT).
/// Outer: #dfdfdf top-left / #0a0a0a bottom-right. Inner: #ffffff / #808080.
struct BevelEdge: View {
    var button = false
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            let outerTL = button ? Color.white : Color(hex: 0xDFDFDF)
            let innerTL = button ? Color(hex: 0xDFDFDF) : Color.white
            ZStack {
                edge(w, h, inset: 0.5, tl: outerTL, br: Color(hex: 0x0A0A0A))
                edge(w, h, inset: 1.5, tl: innerTL, br: Color(hex: 0x808080))
            }
        }
        .allowsHitTesting(false)
    }

    private func edge(_ w: CGFloat, _ h: CGFloat, inset i: CGFloat, tl: Color, br: Color) -> some View {
        ZStack {
            Path { p in p.move(to: CGPoint(x: i, y: h - i)); p.addLine(to: CGPoint(x: i, y: i)); p.addLine(to: CGPoint(x: w - i, y: i)) }
                .stroke(tl, lineWidth: 1)
            Path { p in p.move(to: CGPoint(x: w - i, y: i)); p.addLine(to: CGPoint(x: w - i, y: h - i)); p.addLine(to: CGPoint(x: i, y: h - i)) }
                .stroke(br, lineWidth: 1)
        }
    }
}

/// Window frame drawn behind framed retro tiles (95, XP, 7).
struct RetroWindowFrame: View {
    let chrome: TileChrome
    var body: some View {
        switch chrome {
        case .win95:
            Color(hex: 0xC0C0C0).overlay(BevelEdge())
        case .xp:
            // XP.css window border: inset blues #0831d9 / #166aee / #0855dd and #00138c / #001ea0 / #003bda
            GeometryReader { g in
                let w = g.size.width, h = g.size.height
                ZStack {
                    Color(hex: 0x0855DD)
                    ForEach(Array([(0.5, 0x0831D9, 0x00138C), (1.5, 0x166AEE, 0x001EA0), (2.5, 0x0855DD, 0x003BDA)].enumerated()), id: \.offset) { _, b in
                        Path { p in p.move(to: CGPoint(x: b.0, y: h - b.0)); p.addLine(to: CGPoint(x: b.0, y: b.0)); p.addLine(to: CGPoint(x: w - b.0, y: b.0)) }
                            .stroke(Color(hex: UInt32(b.1)), lineWidth: 1)
                        Path { p in p.move(to: CGPoint(x: w - b.0, y: b.0)); p.addLine(to: CGPoint(x: w - b.0, y: h - b.0)); p.addLine(to: CGPoint(x: b.0, y: h - b.0)) }
                            .stroke(Color(hex: UInt32(b.2)), lineWidth: 1)
                    }
                }
            }
        case .win7:
            // 7.css glass frame: #4580c4 + horizontal tint + diagonal reflections + highlight band
            ZStack {
                Color(hex: 0x4580C4)
                LinearGradient(colors: [.white.opacity(0.4), .black.opacity(0.1), .white.opacity(0.2)], startPoint: .leading, endPoint: .trailing)
                LinearGradient(stops: [.init(color: .white.opacity(0.33), location: 0), .init(color: .white.opacity(0.33), location: 0.18),
                                       .init(color: .clear, location: 0.27)], startPoint: .topLeading, endPoint: .bottomTrailing)
                LinearGradient(stops: [.init(color: .white.opacity(0.33), location: 0), .init(color: .white.opacity(0.33), location: 0.18),
                                       .init(color: .clear, location: 0.27)], startPoint: .topTrailing, endPoint: .bottomLeading)
                LinearGradient(stops: [.init(color: .clear, location: 0.2), .init(color: .white.opacity(0.7), location: 0.4),
                                       .init(color: .clear, location: 0.41)], startPoint: .top, endPoint: .bottom).opacity(0.5)
            }
        default:
            EmptyView()
        }
    }
}

/// Frutiger Aero glass (makeaero window-glass recipe, MIT): diagonal sheen, top shine, white inner edge, soft inner glow.
struct AeroGlassOverlay: View {
    let radius: CGFloat
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        ZStack {
            LinearGradient(stops: [.init(color: .clear, location: 0.26), .init(color: .white.opacity(0.32), location: 0.42),
                                   .init(color: .white.opacity(0.05), location: 0.5), .init(color: .clear, location: 0.64)],
                           startPoint: UnitPoint(x: 0, y: 0.15), endPoint: UnitPoint(x: 1, y: 0.85))
            LinearGradient(stops: [.init(color: .white.opacity(0.68), location: 0), .init(color: .white.opacity(0.2), location: 0.42),
                                   .init(color: .white.opacity(0), location: 0.54)], startPoint: .top, endPoint: .bottom)
            LinearGradient(colors: [.white.opacity(0.12), .black.opacity(0.12)], startPoint: .top, endPoint: .bottom)
            shape.strokeBorder(.white.opacity(0.95), lineWidth: 1).padding(1)
            shape.stroke(.white.opacity(0.28), lineWidth: 14).blur(radius: 12).clipShape(shape)
        }
        .clipShape(shape)
        .allowsHitTesting(false)
    }
}

/// Crisp pixel-art image (title-bar buttons from XP.css / 98.css).
struct PixelImage: View {
    let name: String
    let size: CGFloat
    var body: some View {
        Image(name).resizable().interpolation(.none).frame(width: size, height: size)
    }
}

private struct Win98TitleButton: View {
    let glyph: String
    var body: some View {
        Image(glyph).interpolation(.none)
            .frame(width: 16, height: 14)
            .background(Color(hex: 0xC0C0C0))
            .overlay(BevelEdge(button: true))
    }
}

/// 7.css caption buttons: glassy gradient; close is red with dark side glows.
private struct Win7Caption: View {
    let symbol: String
    var close = false
    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: close ? 9 : 7, weight: .bold))
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.6), radius: 1)
            .frame(width: close ? 40 : 24, height: 17)
            .background(
                Group {
                    if close {
                        ZStack {
                            LinearGradient(stops: [.init(color: Color(hex: 0xE0A197).opacity(0.9), location: 0),
                                                   .init(color: Color(hex: 0xCF796A), location: 0.25), .init(color: Color(hex: 0xCF796A), location: 0.5),
                                                   .init(color: Color(hex: 0xD54F36), location: 0.5), .init(color: Color(hex: 0xD54F36), location: 1)],
                                           startPoint: .top, endPoint: .bottom)
                            RadialGradient(colors: [.black.opacity(0.45), .clear], center: UnitPoint(x: -0.6, y: 0.5), startRadius: 0, endRadius: 24)
                            RadialGradient(colors: [.black.opacity(0.45), .clear], center: UnitPoint(x: 1.6, y: 0.5), startRadius: 0, endRadius: 24)
                        }
                    } else {
                        LinearGradient(stops: [.init(color: .white.opacity(0.5), location: 0), .init(color: .white.opacity(0.3), location: 0.45),
                                               .init(color: .black.opacity(0.1), location: 0.5), .init(color: .black.opacity(0.1), location: 0.75),
                                               .init(color: .white.opacity(0.5), location: 1)], startPoint: .top, endPoint: .bottom)
                    }
                }
            )
            .overlay(Rectangle().stroke(Color.white.opacity(0.65), lineWidth: 0.5))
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
