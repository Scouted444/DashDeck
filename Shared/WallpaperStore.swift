import SwiftUI
import UIKit
import Observation

/// A wallpaper the user picked themselves (for example one downloaded from frutigeraeroarchive.org).
/// Kept only on this device.
@Observable
final class WallpaperStore {
    static let shared = WallpaperStore()
    static let archiveURL = URL(string: "https://frutigeraeroarchive.org/wallpapers")!

    private(set) var image: UIImage?

    private var fileURL: URL {
        let base = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: SharedStore.groupID)
            ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("custom-wallpaper.jpg")
    }

    init() {
        // Widgets have a tight memory limit, so they keep the theme's own background.
        if Bundle.main.bundlePath.hasSuffix(".appex") { return }
        if let data = try? Data(contentsOf: fileURL) { image = UIImage(data: data) }
    }

    func set(_ data: Data) {
        guard let img = UIImage(data: data) else { return }
        // Downscale huge images so the background stays light on memory.
        let maxSide: CGFloat = 2800
        let s = min(1, maxSide / max(img.size.width, img.size.height))
        let size = CGSize(width: img.size.width * s, height: img.size.height * s)
        let scaled = UIGraphicsImageRenderer(size: size).image { _ in img.draw(in: CGRect(origin: .zero, size: size)) }
        try? scaled.jpegData(compressionQuality: 0.9)?.write(to: fileURL, options: .atomic)
        image = scaled
    }

    func clear() {
        try? FileManager.default.removeItem(at: fileURL)
        image = nil
    }
}

/// Draws the user's own wallpaper, filling the space.
struct CustomWallpaper: View {
    let image: UIImage
    var body: some View {
        GeometryReader { g in
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: g.size.width, height: g.size.height)
                .clipped()
        }
    }
}
