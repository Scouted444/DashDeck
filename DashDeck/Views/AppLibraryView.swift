import SwiftUI

struct AppLibraryView: View {
    private let store = DashboardStore.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Tap + to add an app to your dashboard") {
                    ForEach(DashAppKind.allCases) { kind in
                        HStack(spacing: 14) {
                            Image(systemName: kind.symbol)
                                .font(.title3)
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                                .background(kind.tint.gradient, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(kind.title).font(.headline)
                                Text(kind.blurb).font(.subheadline).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if store.isInstalled(kind) {
                                Button { withAnimation { store.remove(kind) } } label: {
                                    Image(systemName: "checkmark.circle.fill").font(.title2).foregroundStyle(.green)
                                }
                                .buttonStyle(.plain)
                            } else {
                                Button { withAnimation { store.add(kind) } } label: {
                                    Image(systemName: "plus.circle.fill").font(.title2).foregroundStyle(kind.tint)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Apps")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        .preferredColorScheme(.dark)
    }
}
