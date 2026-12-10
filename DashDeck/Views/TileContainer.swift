import SwiftUI

struct TileContainer: View {
    let kind: DashAppKind
    let editing: Bool
    let onRemove: () -> Void

    @State private var wiggle = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: kind.symbol)
                    .foregroundStyle(kind.tint)
                Text(kind.title.uppercased())
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
            }
            kind.tile
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(14)
        .frame(height: 180)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color.white.opacity(0.07))
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .strokeBorder(kind.tint.opacity(0.25), lineWidth: 1)
                )
        )
        .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(alignment: .topLeading) {
            if editing {
                Button(action: onRemove) {
                    Image(systemName: "minus.circle.fill")
                        .font(.title2)
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(.white, .red)
                }
                .offset(x: -8, y: -8)
                .transition(.scale)
            }
        }
        .rotationEffect(.degrees(editing ? (wiggle ? 1.3 : -1.3) : 0))
        .animation(editing ? .easeInOut(duration: 0.14).repeatForever(autoreverses: true) : .default, value: wiggle)
        .onChange(of: editing) { _, e in wiggle = e }
        .onAppear { if editing { wiggle = true } }
    }
}
