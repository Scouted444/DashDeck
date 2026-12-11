import SwiftUI

/// Grid of theme cards, each a tiny preview of the home screen.
struct ThemePickerView: View {
    private let themes = ThemeStore.shared
    private let cols = [GridItem(.adaptive(minimum: 150), spacing: 14)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                section("Modern", Theme.modern)
                section("Retro & Classic", Theme.classics)
            }
            .padding(16)
        }
        .background(DashBackground())
        .navigationTitle("Theme")
    }

    private func section(_ title: String, _ list: [Theme]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased()).font(.caption.weight(.bold)).foregroundStyle(.secondary).padding(.top, 8)
            LazyVGrid(columns: cols, spacing: 14) {
                ForEach(list) { theme in
                    Button {
                        withAnimation(.easeInOut(duration: 0.3)) { themes.select(theme) }
                    } label: {
                        ThemeCard(theme: theme, selected: themes.current.id == theme.id)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

struct ThemeCard: View {
    let theme: Theme
    let selected: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            preview
                .frame(height: 150)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(selected ? theme.accent : Color.primary.opacity(0.1), lineWidth: selected ? 3 : 1)
                )
            HStack {
                Text(theme.name).font(.subheadline.weight(.semibold))
                Spacer()
                if selected { Image(systemName: "checkmark.circle.fill").foregroundStyle(theme.accent) }
            }
        }
    }

    /// Mini home screen drawn with the theme's colors.
    private var preview: some View {
        ZStack(alignment: .topLeading) {
            theme.background
            VStack(alignment: .leading, spacing: 6) {
                Capsule().fill(ink.opacity(0.85)).frame(width: 64, height: 8)
                HStack(spacing: 6) {
                    miniTile { Text("7:42") }
                    miniTile { Text("48°") }
                }
                miniTile {
                    HStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 4).fill(theme.accent.gradient).frame(width: 22, height: 22)
                        VStack(alignment: .leading, spacing: 3) {
                            Capsule().fill(ink.opacity(0.8)).frame(width: 50, height: 5)
                            Capsule().fill(ink.opacity(0.4)).frame(width: 32, height: 5)
                        }
                    }
                }
            }
            .foregroundStyle(ink)
            .padding(12)
        }
    }

    private var ink: Color { theme.ink ?? (theme.scheme == .dark ? .white : .black) }

    private func miniTile<C: View>(@ViewBuilder _ content: () -> C) -> some View {
        let r = min(theme.radius * 0.4, 10)
        let shape = RoundedRectangle(cornerRadius: r, style: .continuous)
        return VStack(spacing: 0) {
            if theme.chrome != .none {
                Rectangle().fill(theme.chromeFill).frame(height: 6)
            }
            content()
                .font(.system(size: 18, weight: .semibold, design: theme.fontDesign))
                .frame(maxWidth: .infinity, minHeight: 34, alignment: .bottomLeading)
                .padding(6)
        }
        .background {
            if theme.glass {
                shape.fill(.ultraThinMaterial).overlay(shape.fill(theme.tile))
            } else {
                shape.fill(theme.tile)
            }
        }
        .overlay { if theme.bevel { BevelEdge() } else { shape.strokeBorder(theme.tileStroke, lineWidth: 1) } }
        .clipShape(shape)
        .environment(\.colorScheme, theme.scheme)
    }
}
