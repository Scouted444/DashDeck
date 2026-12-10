import SwiftUI
import Photos
import AVKit
import UniformTypeIdentifiers

// MARK: - Shared thumbnail

struct AssetImage: View {
    let asset: PHAsset
    var targetSize: CGSize = CGSize(width: 300, height: 300)
    var fit = false

    @State private var image: UIImage?

    var body: some View {
        Rectangle()
            .fill(Color.primary.opacity(0.06))
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: fit ? .fit : .fill)
                }
            }
            .clipped()
            .task(id: asset.localIdentifier) {
                image = await PhotoLibrary.image(for: asset, size: targetSize)
            }
    }
}

private struct AccessPrompt: View {
    let title: String
    let icon: String
    private let lib = PhotoLibrary.shared

    var body: some View {
        ContentUnavailableView {
            Label(title, systemImage: icon)
        } description: {
            Text(lib.status == .denied || lib.status == .restricted
                 ? "Access is off. Turn it on in Settings → Privacy → Photos → DashDeck."
                 : "Let DashDeck show your photos and videos.")
        } actions: {
            if lib.status == .notDetermined {
                Button("Allow Access") { Task { await lib.requestAccess() } }.buttonStyle(.borderedProminent)
            }
        }
    }
}

// MARK: - Photos

struct PhotosTile: View {
    var size: TileSize = .small
    private let lib = PhotoLibrary.shared

    var body: some View {
        Group {
            if lib.hasAccess && !lib.photos.isEmpty {
                TimelineView(.periodic(from: .now, by: 6)) { ctx in
                    let pool = min(lib.photos.count, 60)
                    let i = Int(ctx.date.timeIntervalSince1970 / 6) % pool
                    AssetImage(asset: lib.photos[i], targetSize: size == .small ? CGSize(width: 500, height: 500) : CGSize(width: 1000, height: 1000))
                        .id(lib.photos[i].localIdentifier)
                        .transition(.opacity)
                        .animation(.easeInOut(duration: 0.8), value: i)
                }
            } else {
                VStack(spacing: 6) {
                    Image(systemName: "photo.stack").font(.largeTitle).foregroundStyle(.yellow)
                    Text(lib.hasAccess ? "No photos" : "Tap to set up").font(.caption).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .onAppear { lib.loadIfNeeded() }
    }
}

struct PhotosFullView: View {
    private let lib = PhotoLibrary.shared
    @State private var viewerIndex: ViewerIndex?

    private let cols = [GridItem(.adaptive(minimum: 100), spacing: 2)]

    var body: some View {
        Group {
            if lib.hasAccess {
                ScrollView {
                    LazyVGrid(columns: cols, spacing: 2) {
                        ForEach(Array(lib.photos.enumerated()), id: \.element.localIdentifier) { idx, asset in
                            AssetImage(asset: asset)
                                .aspectRatio(1, contentMode: .fit)
                                .onTapGesture { viewerIndex = ViewerIndex(value: idx) }
                        }
                    }
                }
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { viewerIndex = ViewerIndex(value: 0, slideshow: true) } label: {
                            Label("Slideshow", systemImage: "play.fill")
                        }
                        .disabled(lib.photos.isEmpty)
                    }
                }
            } else {
                AccessPrompt(title: "Photos", icon: "photo.on.rectangle.angled")
            }
        }
        .background(DashBackground())
        .onAppear { lib.loadIfNeeded() }
        .fullScreenCover(item: $viewerIndex) { start in
            PhotoViewer(assets: lib.photos, start: start.value, slideshow: start.slideshow)
        }
    }
}

struct ViewerIndex: Identifiable {
    let value: Int
    var slideshow = false
    var id: Int { value }
}

struct PhotoViewer: View {
    let assets: [PHAsset]
    let start: Int
    @State var slideshow: Bool

    @State private var index = 0
    @Environment(\.dismiss) private var dismiss
    private let timer = Timer.publish(every: 4, on: .main, in: .common).autoconnect()

    init(assets: [PHAsset], start: Int, slideshow: Bool) {
        self.assets = assets
        self.start = start
        _slideshow = State(initialValue: slideshow)
        _index = State(initialValue: start)
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            TabView(selection: $index) {
                ForEach(Array(assets.enumerated()), id: \.element.localIdentifier) { idx, asset in
                    AssetImage(asset: asset, targetSize: CGSize(width: 1600, height: 1600), fit: true)
                        .background(Color.black)
                        .tag(idx)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .ignoresSafeArea()
        }
        .overlay(alignment: .top) {
            HStack {
                Button { dismiss() } label: { Image(systemName: "xmark.circle.fill").font(.title) }
                Spacer()
                Button { slideshow.toggle() } label: {
                    Image(systemName: slideshow ? "pause.circle.fill" : "play.circle.fill").font(.title)
                }
            }
            .symbolRenderingMode(.hierarchical)
            .foregroundStyle(.white)
            .padding()
        }
        .onReceive(timer) { _ in
            guard slideshow, !assets.isEmpty else { return }
            withAnimation { index = (index + 1) % assets.count }
        }
    }
}

// MARK: - Videos

enum VideoSource: Identifiable {
    case asset(PHAsset)
    case file(URL)

    var id: String {
        switch self {
        case .asset(let a): return a.localIdentifier
        case .file(let u): return u.absoluteString
        }
    }
}

struct VideosTile: View {
    var size: TileSize = .small
    private let lib = PhotoLibrary.shared

    private var count: Int {
        switch size {
        case .small: return 1
        case .wide: return 2
        case .large: return 4
        }
    }

    var body: some View {
        Group {
            if !lib.videos.isEmpty {
                let vids = Array(lib.videos.prefix(count))
                VStack(spacing: 2) {
                    ForEach(Array(stride(from: 0, to: vids.count, by: 2)), id: \.self) { row in
                        HStack(spacing: 2) {
                            ForEach(vids[row..<min(row + 2, vids.count)], id: \.localIdentifier) { v in
                                AssetImage(asset: v, targetSize: CGSize(width: 600, height: 600))
                            }
                        }
                    }
                }
                .overlay {
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 40))
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(.white, .black.opacity(0.4))
                }
            } else {
                VStack(spacing: 6) {
                    Image(systemName: "film.stack").font(.largeTitle).foregroundStyle(.blue)
                    Text(lib.hasAccess ? "\(VideoFiles.list().count) imported" : "Tap to set up")
                        .font(.caption).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .onAppear { lib.loadIfNeeded() }
    }
}

/// Videos imported from the Files app are copied into DashDeck's Documents/Videos.
enum VideoFiles {
    static var folder: URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("Videos")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    static func list() -> [URL] {
        let urls = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.creationDateKey])) ?? []
        return urls.sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    static func importFile(_ url: URL) {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let dest = folder.appendingPathComponent(url.lastPathComponent)
        try? FileManager.default.removeItem(at: dest)
        try? FileManager.default.copyItem(at: url, to: dest)
    }
}

struct VideosFullView: View {
    private let lib = PhotoLibrary.shared
    @State private var playing: VideoSource?
    @State private var files: [URL] = VideoFiles.list()
    @State private var importing = false

    private let cols = [GridItem(.adaptive(minimum: 150), spacing: 8)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if !files.isEmpty {
                    Text("Imported").font(.title3.bold())
                    ForEach(files, id: \.self) { url in
                        Button { playing = .file(url) } label: {
                            HStack {
                                Image(systemName: "film").foregroundStyle(.blue)
                                Text(url.deletingPathExtension().lastPathComponent).lineLimit(1)
                                Spacer()
                                Image(systemName: "play.fill")
                            }
                            .padding()
                            .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button(role: .destructive) {
                                try? FileManager.default.removeItem(at: url)
                                files = VideoFiles.list()
                            } label: { Label("Delete", systemImage: "trash") }
                        }
                    }
                }

                Text("From Photos").font(.title3.bold())
                if lib.hasAccess {
                    if lib.videos.isEmpty {
                        Text("No videos in your library.").foregroundStyle(.secondary)
                    }
                    LazyVGrid(columns: cols, spacing: 8) {
                        ForEach(lib.videos, id: \.localIdentifier) { asset in
                            AssetImage(asset: asset)
                                .aspectRatio(16 / 10, contentMode: .fit)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(alignment: .bottomTrailing) {
                                    Text(duration(asset.duration))
                                        .font(.caption.weight(.semibold)).monospacedDigit()
                                        .padding(.horizontal, 6).padding(.vertical, 2)
                                        .background(.black.opacity(0.6), in: Capsule())
                                        .padding(6)
                                }
                                .onTapGesture { playing = .asset(asset) }
                        }
                    }
                } else {
                    AccessPrompt(title: "Videos", icon: "play.rectangle.fill")
                }
            }
            .padding()
        }
        .background(DashBackground())
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { importing = true } label: { Label("Import", systemImage: "square.and.arrow.down") }
            }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.movie, .video, .mpeg4Movie, .quickTimeMovie],
                      allowsMultipleSelection: true) { result in
            if case .success(let urls) = result {
                urls.forEach(VideoFiles.importFile)
                files = VideoFiles.list()
            }
        }
        .onAppear { lib.loadIfNeeded() }
        .fullScreenCover(item: $playing) { src in VideoPlayerScreen(source: src) }
    }

    private func duration(_ t: TimeInterval) -> String {
        let s = Int(t)
        return s >= 3600 ? String(format: "%d:%02d:%02d", s / 3600, (s % 3600) / 60, s % 60)
                         : String(format: "%d:%02d", s / 60, s % 60)
    }
}

struct VideoPlayerScreen: View {
    let source: VideoSource
    @State private var player: AVPlayer?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let player {
                VideoPlayer(player: player).ignoresSafeArea()
            } else {
                ProgressView().tint(.white)
            }
        }
        .overlay(alignment: .topLeading) {
            Button { dismiss() } label: {
                Image(systemName: "xmark.circle.fill").font(.title).symbolRenderingMode(.hierarchical).foregroundStyle(.white)
            }
            .padding()
        }
        .task {
            switch source {
            case .file(let url):
                player = AVPlayer(url: url)
            case .asset(let asset):
                if let item = await PhotoLibrary.playerItem(for: asset) { player = AVPlayer(playerItem: item) }
            }
            player?.play()
        }
        .onDisappear { player?.pause() }
    }
}
