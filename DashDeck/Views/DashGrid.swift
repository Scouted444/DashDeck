import SwiftUI

/// Tells `DashGrid` how many cells a tile takes up.
struct TileSizeKey: LayoutValueKey {
    static let defaultValue: TileSize = .small
}

extension View {
    func tileSize(_ size: TileSize) -> some View { layoutValue(key: TileSizeKey.self, value: size) }
}

/// Home-screen style grid: small = 1×1, wide = 2×1, large = 2×2.
/// Tiles are packed in order into the first spot they fit, like iOS widgets.
struct DashGrid: Layout {
    var columns: Int
    var spacing: CGFloat = 12
    /// Row height as a fraction of a column's width.
    var rowRatio: CGFloat = 0.92

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 390
        return CGSize(width: width, height: frames(width: width, subviews: subviews).height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = frames(width: bounds.width, subviews: subviews)
        for (sub, f) in zip(subviews, result.frames) {
            sub.place(at: CGPoint(x: bounds.minX + f.minX, y: bounds.minY + f.minY),
                      anchor: .topLeading,
                      proposal: ProposedViewSize(width: f.width, height: f.height))
        }
    }

    private func frames(width: CGFloat, subviews: Subviews) -> (frames: [CGRect], height: CGFloat) {
        let cols = max(1, columns)
        let cell = max(0, (width - CGFloat(cols - 1) * spacing) / CGFloat(cols))
        let rowH = cell * rowRatio
        var occupied: [[Bool]] = []
        var out: [CGRect] = []

        for sub in subviews {
            let size = sub[TileSizeKey.self]
            let w = min(size.columns, cols)
            let h = size.rows
            var row = 0
            var placed = false
            while !placed {
                while occupied.count < row + h { occupied.append(Array(repeating: false, count: cols)) }
                for col in 0...(cols - w) {
                    var free = true
                    for r in row..<(row + h) {
                        for c in col..<(col + w) where occupied[r][c] { free = false }
                    }
                    if free {
                        for r in row..<(row + h) { for c in col..<(col + w) { occupied[r][c] = true } }
                        out.append(CGRect(x: CGFloat(col) * (cell + spacing),
                                          y: CGFloat(row) * (rowH + spacing),
                                          width: CGFloat(w) * cell + CGFloat(w - 1) * spacing,
                                          height: CGFloat(h) * rowH + CGFloat(h - 1) * spacing))
                        placed = true
                        break
                    }
                }
                row += 1
            }
        }

        var rows = occupied.count
        while rows > 0 && !occupied[rows - 1].contains(true) { rows -= 1 }
        let height = rows == 0 ? 0 : CGFloat(rows) * rowH + CGFloat(rows - 1) * spacing
        return (out, height)
    }
}
