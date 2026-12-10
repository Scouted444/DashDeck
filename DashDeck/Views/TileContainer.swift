import SwiftUI

/// Card that holds one tile on the home grid.
struct TileContainer: View {
    let tile: DashTile
    var editing = false

    @State private var wiggle = false
    @State private var hovering = false
    private let store = DashboardStore.shared
    private let themes = ThemeStore.shared
    private let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background { tileBackground }
            .overlay(shape.strokeBorder(themes.current.tileStroke, lineWidth: 1))
            .clipShape(shape)
            .contentShape(shape)
            .scaleEffect(hovering && !editing ? 1.015 : 1)
            .shadow(color: .black.opacity(hovering && !editing ? 0.35 : 0), radius: 18, y: 8)
            .animation(.easeOut(duration: 0.18), value: hovering)
            .onHover { hovering = $0 }  // Mac / iPad pointer
            .overlay(alignment: .topLeading) { if editing { removeButton } }
            .overlay(alignment: .topTrailing) { if editing { sizeMenu } }
            .rotationEffect(.degrees(editing ? (wiggle ? 0.9 : -0.9) : 0))
            .animation(editing ? .easeInOut(duration: 0.14).repeatForever(autoreverses: true) : .default, value: wiggle)
            .onChange(of: editing) { _, e in wiggle = e }
            .onAppear { if editing { wiggle = true } }
    }

    @ViewBuilder private var content: some View {
        if tile.kind.isFullBleed {
            tile.kind.tile(tile.size)
                .overlay(alignment: .topLeading) {
                    label
                        .environment(\.colorScheme, .dark)
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(.black.opacity(0.45), in: Capsule())
                        .padding(10)
                }
        } else {
            VStack(alignment: .leading, spacing: 6) {
                label
                tile.kind.tile(tile.size)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            }
            .padding(14)
        }
    }

    @ViewBuilder private var tileBackground: some View {
        if themes.current.glass {
            shape.fill(.ultraThinMaterial)
        } else {
            shape.fill(themes.current.tile)
        }
    }

    private var label: some View {
        HStack(spacing: 5) {
            Image(systemName: tile.kind.symbol).foregroundStyle(tile.kind.tint)
            Text(tile.kind.title).foregroundStyle(.secondary)
        }
        .font(.caption.weight(.semibold))
    }

    private var removeButton: some View {
        Button { store.remove(tile.kind) } label: {
            Image(systemName: "minus")
                .font(.system(size: 13, weight: .heavy))
                .foregroundStyle(.white)
                .frame(width: 26, height: 26)
                .background(Circle().fill(Color(white: 0.3)))
        }
        .offset(x: -6, y: -6)
        .transition(.scale)
    }

    private var sizeMenu: some View {
        Menu {
            ForEach(TileSize.allCases) { s in
                Button { store.setSize(tile.kind, s) } label: {
                    Label(s.label, systemImage: tile.size == s ? "checkmark" : s.symbol)
                }
            }
        } label: {
            Image(systemName: "arrow.up.left.and.arrow.down.right")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 26, height: 26)
                .background(Circle().fill(Color(white: 0.3)))
        }
        .offset(x: 6, y: -6)
        .transition(.scale)
    }
}
