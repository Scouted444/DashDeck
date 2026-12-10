import Photos
import UIKit
import AVFoundation
import Observation

@Observable
final class PhotoLibrary {
    static let shared = PhotoLibrary()

    var status: PHAuthorizationStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)
    var photos: [PHAsset] = []
    var videos: [PHAsset] = []

    var hasAccess: Bool { status == .authorized || status == .limited }

    func requestAccess() async {
        let s = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        await MainActor.run {
            status = s
            load()
        }
    }

    func load() {
        guard hasAccess else { return }
        photos = fetch(.image, limit: 500)
        videos = fetch(.video, limit: 300)
    }

    func loadIfNeeded() {
        if hasAccess && photos.isEmpty && videos.isEmpty { load() }
    }

    private func fetch(_ type: PHAssetMediaType, limit: Int) -> [PHAsset] {
        let opts = PHFetchOptions()
        opts.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        opts.fetchLimit = limit
        let result = PHAsset.fetchAssets(with: type, options: opts)
        var out: [PHAsset] = []
        out.reserveCapacity(result.count)
        result.enumerateObjects { a, _, _ in out.append(a) }
        return out
    }

    // MARK: Loading helpers

    static func image(for asset: PHAsset, size: CGSize) async -> UIImage? {
        await withCheckedContinuation { cont in
            let o = PHImageRequestOptions()
            o.deliveryMode = .highQualityFormat // exactly one callback
            o.resizeMode = .fast
            o.isNetworkAccessAllowed = true
            PHImageManager.default().requestImage(for: asset, targetSize: size, contentMode: .aspectFill, options: o) { img, _ in
                cont.resume(returning: img)
            }
        }
    }

    static func playerItem(for asset: PHAsset) async -> AVPlayerItem? {
        await withCheckedContinuation { cont in
            let o = PHVideoRequestOptions()
            o.isNetworkAccessAllowed = true
            o.deliveryMode = .automatic
            PHImageManager.default().requestPlayerItem(forVideo: asset, options: o) { item, _ in
                cont.resume(returning: item)
            }
        }
    }
}
