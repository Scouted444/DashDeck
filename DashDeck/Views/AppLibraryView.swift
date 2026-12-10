import SwiftUI

/// "Add App" sheet: a grid of app cards. Tap one to preview it at each size.
struct AppLibraryView: View {
    private let store = DashboardStore.shared
    @Environment(\.dismiss) private var dismiss
    @State private var selected: DashAppKind?

    private let cols = [GridItem(.adaptive(minimum: 160), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: cols, spacing: 12) {
                    ForEach(DashAppKind.allCases) { kind in
                        AppCard(kind: kind, installed: store.isInstalled(kind)) { selected = kind }
                    }
                }
                .padding(16)
            }
            .background(DashBackground())
            .navigationTitle("Apps")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.bold() }
            }
            .sheet(item: $selected) { kind in
                AppDetailSheet(kind: kind)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
                    .presentationBackground(.ultraThinMaterial)
            }
        }
        .preferredColorScheme(.dark)
    }
}

private struct AppCard: View {
    let kind: DashAppKind
    let installed: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: kind.symbol)
                        .font(.title2)
                        .foregroundStyle(.white)
                        .frame(width: 48, height: 48)
                        .background(kind.tint.gradient, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                    Spacer()
                    Image(systemName: installed ? "checkmark.circle.fill" : "plus.circle.fill")
                        .font(.title3)
                        .foregroundStyle(installed ? .green : .white.opacity(0.5))
                }
                Text(kind.title).font(.headline).foregroundStyle(.white)
                Text(kind.blurb)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2, reservesSpace: true)
                    .multilineTextAlignment(.leading)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color(white: 0.11))
                    .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(installed ? kind.tint.opacity(0.5) : .white.opacity(0.06), lineWidth: 1))
            )
        }
        .buttonStyle(.plain)
    }
}

/// Live preview of the tile with a size picker.
private struct AppDetailSheet: View {
    let kind: DashAppKind
    private let store = DashboardStore.shared
    @Environment(\.dismiss) private var dismiss
    @State private var size: TileSize = .small

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(kind.title).font(.title2.bold())
                    Text(kind.blurb).font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
            }

            GeometryReader { geo in
                let cell = (min(geo.size.width, 380) - 12) / 2
                let w = size == .small ? cell : cell * 2 + 12
                let h = size == .large ? cell * 0.92 * 2 + 12 : cell * 0.92
                TileContainer(tile: DashTile(kind: kind, size: size))
                    .frame(width: w, height: h)
                    .allowsHitTesting(false)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .animation(.spring(duration: 0.35), value: size)
            }
            .frame(minHeight: 200)

            Picker("Size", selection: $size) {
                ForEach(TileSize.allCases) { s in Text(s.label).tag(s) }
            }
            .pickerStyle(.segmented)

            HStack(spacing: 12) {
                if store.isInstalled(kind) {
                    Button(role: .destructive) { store.remove(kind); dismiss() } label: {
                        Text("Remove").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    Button { store.setSize(kind, size); dismiss() } label: {
                        Text("Update Size").bold().frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                } else {
                    Button { store.add(kind, size: size); dismiss() } label: {
                        Label("Add to Dashboard", systemImage: "plus").bold().frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(kind.tint)
                }
            }
            .controlSize(.large)
        }
        .padding(20)
        .onAppear { size = store.size(of: kind) ?? kind.defaultSize }
        .preferredColorScheme(.dark)
    }
}
