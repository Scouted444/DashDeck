import SwiftUI

/// Grid of theme cards, each a tiny preview of the home screen.
struct ThemePickerView: View {
    private let themes = ThemeStore.shared
    private let cols = [GridItem(.adaptive(minimum: 150), spacing: 14)]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: cols, spacing: 14) {
                ForEach(Theme.all) { theme in
                    Button {
                        withAnimation(.easeInOut(duration: 0.3)) { themes.select(theme) }
                    } label: {
                        ThemeCard(theme: theme, selected: themes.current.id == theme.id)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(16)
        }
        .background(DashBackground())
        .navigationTitle("Theme")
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
                    miniTile { Text("7:42").font(.system(size: 18, weight: .semibold, design: .rounded)) }
                    miniTile { Text("48°").font(.system(size: 18, weight: .semibold, design: .rounded)) }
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

    private var ink: Color { theme.scheme == .dark ? .white : .black }

    private func miniTile<C: View>(@ViewBuilder _ content: () -> C) -> some View {
        content()
            .frame(maxWidth: .infinity, minHeight: 40, alignment: .bottomLeading)
            .padding(8)
            .background {
                let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
                if theme.glass {
                    shape.fill(.ultraThinMaterial)
                } else {
                    shape.fill(theme.tile)
                }
            }
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(theme.tileStroke, lineWidth: 1))
            .environment(\.colorScheme, theme.scheme)
    }
}
