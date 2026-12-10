import WidgetKit
import SwiftUI
import AppIntents
import UIKit

// MARK: - Button actions (run in the background, no need to open the app)

struct SpotifyPlayPauseIntent: AppIntent {
    static var title: LocalizedStringResource = "Play or Pause Spotify"
    func perform() async throws -> some IntentResult {
        await SpotifyAuth.togglePlayback()
        try? await Task.sleep(for: .milliseconds(500)) // let Spotify update before the widget reloads
        return .result()
    }
}

struct SpotifyNextIntent: AppIntent {
    static var title: LocalizedStringResource = "Next Track on Spotify"
    func perform() async throws -> some IntentResult {
        await SpotifyAuth.next()
        try? await Task.sleep(for: .milliseconds(600))
        return .result()
    }
}

struct SpotifyPreviousIntent: AppIntent {
    static var title: LocalizedStringResource = "Previous Track on Spotify"
    func perform() async throws -> some IntentResult {
        await SpotifyAuth.previous()
        try? await Task.sleep(for: .milliseconds(600))
        return .result()
    }
}

// MARK: - Timeline

struct SpotifyEntry: TimelineEntry {
    enum Status { case notConnected, idle, playing }
    let date: Date
    let status: Status
    var title = ""
    var artist = ""
    var isPlaying = false
    var art: UIImage?
}

struct SpotifyProvider: TimelineProvider {
    func placeholder(in context: Context) -> SpotifyEntry {
        SpotifyEntry(date: .now, status: .playing, title: "Song Title", artist: "Artist", isPlaying: true)
    }

    func getSnapshot(in context: Context, completion: @escaping (SpotifyEntry) -> Void) {
        if context.isPreview { completion(placeholder(in: context)); return }
        Task { completion(await load()) }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SpotifyEntry>) -> Void) {
        Task {
            let entry = await load()
            // Widgets can't refresh every second; DashDeck and the buttons trigger reloads too.
            let minutes: Double = entry.isPlaying ? 3 : 15
            completion(Timeline(entries: [entry], policy: .after(.now.addingTimeInterval(minutes * 60))))
        }
    }

    private func load() async -> SpotifyEntry {
        guard SpotifyAuth.isConnected else { return SpotifyEntry(date: .now, status: .notConnected) }
        guard let p = try? await SpotifyAuth.nowPlaying() else { return SpotifyEntry(date: .now, status: .idle) }
        return SpotifyEntry(date: .now, status: .playing, title: p.title, artist: p.artist,
                            isPlaying: p.isPlaying, art: await Self.thumbnail(p.artURL))
    }

    /// Downloads album art and shrinks it (widgets have a tight memory limit).
    private static func thumbnail(_ url: URL?) async -> UIImage? {
        guard let url, let r = try? await URLSession.shared.data(from: url), let img = UIImage(data: r.0) else { return nil }
        let size = CGSize(width: 240, height: 240)
        return UIGraphicsImageRenderer(size: size).image { _ in img.draw(in: CGRect(origin: .zero, size: size)) }
    }
}

// MARK: - Views

private let spotifyGreen = Color(red: 0.12, green: 0.84, blue: 0.38)

struct SpotifyWidgetView: View {
    let entry: SpotifyEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let theme = ThemeStore.saved
        Group {
            switch entry.status {
            case .notConnected:
                message("Connect Spotify", "Open DashDeck → Settings → Spotify")
            case .idle:
                VStack(alignment: .leading, spacing: 4) {
                    logo
                    Spacer(minLength: 0)
                    Text("Nothing playing").font(.headline)
                    Text("Tap ▶ to resume").font(.caption).foregroundStyle(.secondary)
                    controls(size: 30).padding(.top, 4)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            case .playing:
                if family == .systemSmall { small } else { medium }
            }
        }
        .foregroundStyle(.primary)
        .environment(\.colorScheme, theme.scheme)
        .containerBackground(for: .widget) { theme.background }
        .widgetURL(URL(string: "dashdeck://spotify"))
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .top) {
                art(size: 52)
                Spacer(minLength: 0)
                logo
            }
            Spacer(minLength: 2)
            Text(entry.title).font(.subheadline.weight(.semibold)).lineLimit(1)
            Text(entry.artist).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
            controls(size: 26).padding(.top, 4)
        }
    }

    private var medium: some View {
        HStack(spacing: 14) {
            art(size: 118)
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(entry.isPlaying ? "NOW PLAYING" : "PAUSED")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(spotifyGreen)
                    Spacer()
                    logo
                }
                Text(entry.title).font(.headline).lineLimit(2)
                Text(entry.artist).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                Spacer(minLength: 0)
                controls(size: 34)
            }
        }
    }

    private var logo: some View {
        Image(systemName: "waveform")
            .font(.caption.weight(.bold))
            .foregroundStyle(.black)
            .frame(width: 22, height: 22)
            .background(spotifyGreen, in: Circle())
    }

    private func art(size: CGFloat) -> some View {
        Group {
            if let img = entry.art {
                Image(uiImage: img).resizable().scaledToFill()
            } else {
                ZStack {
                    LinearGradient(colors: [spotifyGreen, spotifyGreen.opacity(0.4)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    Image(systemName: "music.note").font(.system(size: size * 0.4)).foregroundStyle(.white)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.14, style: .continuous))
    }

    private func controls(size: CGFloat) -> some View {
        HStack {
            Button(intent: SpotifyPreviousIntent()) { Image(systemName: "backward.fill").font(.system(size: size * 0.55)) }
            Spacer(minLength: 0)
            Button(intent: SpotifyPlayPauseIntent()) {
                Image(systemName: entry.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                    .font(.system(size: size))
                    .foregroundStyle(spotifyGreen)
            }
            Spacer(minLength: 0)
            Button(intent: SpotifyNextIntent()) { Image(systemName: "forward.fill").font(.system(size: size * 0.55)) }
        }
        .buttonStyle(.plain)
        .frame(maxWidth: family == .systemSmall ? .infinity : 200)
    }

    private func message(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            logo
            Spacer(minLength: 0)
            Text(title).font(.headline)
            Text(detail).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SpotifyWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "DashDeckSpotify", provider: SpotifyProvider()) { entry in
            SpotifyWidgetView(entry: entry)
        }
        .configurationDisplayName("Spotify")
        .description("What's playing on Spotify, with play/pause and skip. Works on the CarPlay Dashboard.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
