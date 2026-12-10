import SwiftUI
import MediaPlayer

struct MusicTile: View {
    private let music = MusicService.shared

    var body: some View {
        HStack(spacing: 12) {
            Artwork(item: music.nowPlaying, size: 64)
            VStack(alignment: .leading, spacing: 4) {
                Text(music.nowPlaying?.title ?? "Not Playing")
                    .font(.headline)
                    .lineLimit(2)
                Text(music.nowPlaying?.artist ?? "Tap to pick music")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer(minLength: 0)
                HStack(spacing: 22) {
                    Button { music.previous() } label: { Image(systemName: "backward.fill") }
                    Button { music.togglePlay() } label: {
                        Image(systemName: music.isPlaying ? "pause.fill" : "play.fill").font(.title2)
                    }
                    Button { music.next() } label: { Image(systemName: "forward.fill") }
                }
                .buttonStyle(.plain)
                .disabled(music.nowPlaying == nil)
            }
            Spacer(minLength: 0)
        }
    }
}

struct Artwork: View {
    let item: MPMediaItem?
    let size: CGFloat

    var body: some View {
        Group {
            if let img = item?.artwork?.image(at: CGSize(width: size * 2, height: size * 2)) {
                Image(uiImage: img).resizable().scaledToFill()
            } else {
                ZStack {
                    LinearGradient(colors: [.pink, .purple], startPoint: .topLeading, endPoint: .bottomTrailing)
                    Image(systemName: "music.note").font(.system(size: size * 0.4)).foregroundStyle(.white)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.14, style: .continuous))
    }
}

struct MusicFullView: View {
    private let music = MusicService.shared

    var body: some View {
        Group {
            if music.authorized {
                List {
                    Section { NowPlayingCard() }
                        .listRowBackground(Color.clear)
                    Section("Library") {
                        NavigationLink { SongsView() } label: { Label("All Songs", systemImage: "music.note") }
                    }
                    Section("Playlists") {
                        let lists = music.playlists
                        if lists.isEmpty {
                            Text("No playlists in your library").foregroundStyle(.secondary)
                        }
                        ForEach(lists, id: \.persistentID) { pl in
                            NavigationLink {
                                SongsView(title: pl.name ?? "Playlist", items: pl.items)
                            } label: {
                                HStack {
                                    Artwork(item: pl.representativeItem, size: 44)
                                    VStack(alignment: .leading) {
                                        Text(pl.name ?? "Playlist")
                                        Text("\(pl.count) songs").font(.caption).foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    }
                }
            } else {
                ContentUnavailableView {
                    Label("Music Library", systemImage: "music.note.list")
                } description: {
                    Text("Let DashDeck play songs from your Apple Music library.")
                } actions: {
                    Button("Allow Access") { music.requestAccess() }.buttonStyle(.borderedProminent)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(DashBackground())
    }
}

struct NowPlayingCard: View {
    private let music = MusicService.shared

    var body: some View {
        VStack(spacing: 14) {
            Artwork(item: music.nowPlaying, size: 220)
                .shadow(radius: 20)
            VStack(spacing: 4) {
                Text(music.nowPlaying?.title ?? "Not Playing").font(.title2.bold()).lineLimit(1)
                Text(music.nowPlaying?.artist ?? "Pick a song below").foregroundStyle(.secondary).lineLimit(1)
            }
            HStack(spacing: 44) {
                Button { music.previous() } label: { Image(systemName: "backward.fill").font(.title) }
                Button { music.togglePlay() } label: {
                    Image(systemName: music.isPlaying ? "pause.circle.fill" : "play.circle.fill").font(.system(size: 64))
                }
                Button { music.next() } label: { Image(systemName: "forward.fill").font(.title) }
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical)
    }
}

struct SongsView: View {
    var title = "Songs"
    var items: [MPMediaItem]? = nil

    private let music = MusicService.shared
    @State private var songs: [MPMediaItem] = []
    @State private var search = ""

    private var filtered: [MPMediaItem] {
        guard !search.isEmpty else { return songs }
        return songs.filter {
            ($0.title ?? "").localizedCaseInsensitiveContains(search) ||
            ($0.artist ?? "").localizedCaseInsensitiveContains(search)
        }
    }

    var body: some View {
        List {
            if !songs.isEmpty {
                Button { music.play(songs, shuffle: true) } label: {
                    Label("Shuffle", systemImage: "shuffle")
                }
            }
            ForEach(filtered, id: \.persistentID) { song in
                Button { music.play(songs, startAt: song) } label: {
                    HStack {
                        Artwork(item: song, size: 44)
                        VStack(alignment: .leading) {
                            Text(song.title ?? "Unknown").foregroundStyle(.primary)
                            Text(song.artist ?? "").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if music.nowPlaying?.persistentID == song.persistentID {
                            Image(systemName: "speaker.wave.2.fill").foregroundStyle(.pink)
                        }
                    }
                }
            }
        }
        .searchable(text: $search)
        .navigationTitle(title)
        .task { if songs.isEmpty { songs = items ?? music.songs } }
    }
}
