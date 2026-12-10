import SwiftUI
import AuthenticationServices

private let spotifyGreen = Color(red: 0.12, green: 0.84, blue: 0.38)

struct SpotifyTile: View {
    var size: TileSize = .small
    private let spotify = SpotifyService.shared

    var body: some View {
        if spotify.isConnected {
            NowPlayingTileLayout(
                size: size,
                title: spotify.nowPlaying?.title ?? "Nothing playing",
                subtitle: spotify.nowPlaying?.artist ?? "Tap to pick a playlist",
                art: spotify.artImage,
                accent: spotifyGreen,
                isPlaying: spotify.nowPlaying?.isPlaying ?? false,
                enabled: true,
                onPrevious: { Task { await spotify.previous() } },
                onToggle: { Task { await spotify.togglePlay() } },
                onNext: { Task { await spotify.next() } })
        } else {
            VStack(alignment: .leading, spacing: 4) {
                Spacer(minLength: 0)
                Image(systemName: "link.circle.fill").font(.title).foregroundStyle(spotifyGreen)
                Text("Connect Spotify").font(.headline)
                Text("Tap to set up").font(.caption).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct SpotifyFullView: View {
    private let spotify = SpotifyService.shared
    @State private var showLiked = false

    var body: some View {
        Group {
            if spotify.isConnected {
                connected
            } else {
                ScrollView { SpotifySetupView().padding() }
            }
        }
        .background(DashBackground())
        .task {
            if spotify.isConnected {
                spotify.start()
                await spotify.refreshPlayback()
                if spotify.playlists.isEmpty { await spotify.loadLibrary() }
            }
        }
    }

    private var connected: some View {
        List {
            Section {
                SpotifyNowPlayingCard()
            }
            .listRowBackground(Color.clear)

            if let err = spotify.errorMessage {
                Section {
                    Label(err, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.yellow)
                        .font(.subheadline)
                }
            }

            Section {
                Button { Task { await spotify.shuffleLiked() } } label: {
                    row(title: "Shuffle Liked Songs", subtitle: "\(spotify.likedSongs.count) recent likes",
                        image: nil, symbol: "shuffle")
                }
                NavigationLink {
                    SpotifyLikedView()
                } label: {
                    row(title: "Liked Songs", subtitle: "Most recent 50", image: nil, symbol: "heart.fill")
                }
            }

            Section("Playlists") {
                if spotify.playlists.isEmpty {
                    Text(spotify.isBusy ? "Loading…" : "No playlists").foregroundStyle(.secondary)
                }
                ForEach(spotify.playlists) { pl in
                    Button { Task { await spotify.play(playlist: pl) } } label: {
                        row(title: pl.name,
                            subtitle: pl.trackCount.map { "\($0) songs" } ?? (pl.owner ?? "Playlist"),
                            image: pl.imageURL, symbol: "music.note.list")
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .refreshable { await spotify.loadLibrary() }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { DevicePicker() }
        }
    }

    private func row(title: String, subtitle: String, image: URL?, symbol: String) -> some View {
        HStack(spacing: 12) {
            RemoteArt(url: image, symbol: symbol, size: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).foregroundStyle(.primary).lineLimit(1)
                Text(subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer()
            Image(systemName: "play.fill").font(.caption).foregroundStyle(spotifyGreen)
        }
    }
}

struct SpotifyNowPlayingCard: View {
    private let spotify = SpotifyService.shared

    var body: some View {
        VStack(spacing: 14) {
            ArtImage(image: spotify.artImage, accent: spotifyGreen, size: 220)
                .shadow(color: .black.opacity(0.5), radius: 20, y: 10)
            VStack(spacing: 4) {
                Text(spotify.nowPlaying?.title ?? "Nothing playing").font(.title2.bold()).lineLimit(1)
                Text(spotify.nowPlaying?.artist ?? "Pick a playlist below").foregroundStyle(.secondary).lineLimit(1)
            }
            if let np = spotify.nowPlaying, np.durationMs > 0 {
                TimelineView(.periodic(from: .now, by: 1)) { ctx in
                    let elapsed = np.isPlaying ? ctx.date.timeIntervalSince(np.fetchedAt) * 1000 : 0
                    let pos = min(Double(np.progressMs) + elapsed, Double(np.durationMs))
                    ProgressView(value: pos, total: Double(np.durationMs))
                        .tint(spotifyGreen)
                }
                .padding(.horizontal, 30)
            }
            HStack(spacing: 44) {
                Button { Task { await spotify.previous() } } label: { Image(systemName: "backward.fill").font(.title) }
                Button { Task { await spotify.togglePlay() } } label: {
                    Image(systemName: (spotify.nowPlaying?.isPlaying ?? false) ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 64))
                }
                Button { Task { await spotify.next() } } label: { Image(systemName: "forward.fill").font(.title) }
            }
            .buttonStyle(.plain)
            if let device = spotify.nowPlaying?.deviceName {
                Label("Playing on \(device)", systemImage: "hifispeaker.fill")
                    .font(.caption)
                    .foregroundStyle(spotifyGreen)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical)
    }
}

struct SpotifyLikedView: View {
    private let spotify = SpotifyService.shared

    var body: some View {
        List(spotify.likedSongs) { t in
            Button { Task { await spotify.play(track: t, in: spotify.likedSongs) } } label: {
                HStack(spacing: 12) {
                    RemoteArt(url: t.imageURL, symbol: "music.note", size: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(t.name).foregroundStyle(.primary).lineLimit(1)
                        Text(t.artist).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer()
                    if spotify.nowPlaying?.uri == t.uri {
                        Image(systemName: "speaker.wave.2.fill").foregroundStyle(spotifyGreen)
                    }
                }
            }
        }
        .navigationTitle("Liked Songs")
        .task { if spotify.likedSongs.isEmpty { await spotify.loadLikedSongs() } }
    }
}

private struct DevicePicker: View {
    private let spotify = SpotifyService.shared

    var body: some View {
        Menu {
            if spotify.devices.isEmpty {
                Text("No devices. Open Spotify on a device.")
            }
            ForEach(spotify.devices) { d in
                Button { Task { await spotify.transfer(to: d) } } label: {
                    Label(d.name, systemImage: d.isActive ? "checkmark" : icon(d.type))
                }
            }
            Divider()
            Button { Task { await spotify.loadDevices() } } label: { Label("Refresh", systemImage: "arrow.clockwise") }
        } label: {
            Image(systemName: "hifispeaker.2.fill")
        }
        .task { await spotify.loadDevices() }
    }

    private func icon(_ type: String) -> String {
        switch type.lowercased() {
        case "smartphone": return "iphone"
        case "computer": return "laptopcomputer"
        case "speaker": return "hifispeaker.fill"
        case "tv": return "tv"
        case "automobile": return "car.fill"
        default: return "speaker.wave.2"
        }
    }
}

/// Image from a URL with a symbol placeholder.
struct RemoteArt: View {
    let url: URL?
    let symbol: String
    let size: CGFloat

    var body: some View {
        AsyncImage(url: url) { phase in
            if let img = phase.image {
                img.resizable().scaledToFill()
            } else {
                ZStack {
                    Color.primary.opacity(0.1)
                    Image(systemName: symbol).foregroundStyle(spotifyGreen)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

/// Connect / disconnect + Client ID. Used in the Spotify app and in Settings.
struct SpotifySetupView: View {
    var compact = false
    private let spotify = SpotifyService.shared
    @Environment(\.webAuthenticationSession) private var webAuth
    @State private var clientIDField = ""
    @State private var connecting = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if !compact {
                HStack(spacing: 12) {
                    Image(systemName: "waveform")
                        .font(.title2.bold())
                        .foregroundStyle(.black)
                        .frame(width: 52, height: 52)
                        .background(spotifyGreen, in: Circle())
                    VStack(alignment: .leading) {
                        Text("Connect Spotify").font(.title2.bold())
                        Text("Control playback, play playlists and liked songs — on the phone and in CarPlay.")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                }
            }

            if spotify.isConnected {
                Label("Connected", systemImage: "checkmark.circle.fill").foregroundStyle(spotifyGreen)
                Button("Disconnect", role: .destructive) { spotify.disconnect() }
            } else {
                if !compact {
                    VStack(alignment: .leading, spacing: 8) {
                        step(1, "Go to developer.spotify.com/dashboard and create an app.")
                        step(2, "Add the redirect URI  dashdeck://spotify-callback  and tick Web API.")
                        step(3, "Copy the app's Client ID and paste it below.")
                    }
                    .font(.subheadline)
                }

                TextField("Spotify Client ID", text: $clientIDField)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.body.monospaced())
                    .padding(12)
                    .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
                    .onSubmit { spotify.clientID = clientIDField }

                Button {
                    spotify.clientID = clientIDField
                    connecting = true
                    Task {
                        await spotify.connect(using: webAuth)
                        connecting = false
                    }
                } label: {
                    HStack {
                        if connecting { ProgressView().tint(.black) }
                        Text("Connect with Spotify").bold()
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(spotifyGreen)
                .foregroundStyle(.black)
                .controlSize(.large)
                .disabled(clientIDField.trimmingCharacters(in: .whitespaces).isEmpty || connecting)

                Text("Needs Spotify Premium. Spotify limits personal developer apps to 5 users.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            if let err = spotify.errorMessage {
                Label(err, systemImage: "exclamationmark.triangle.fill").font(.footnote).foregroundStyle(.yellow)
            }
        }
        .onAppear { clientIDField = spotify.clientID }
    }

    private func step(_ n: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(n)")
                .font(.caption.bold())
                .frame(width: 22, height: 22)
                .background(Circle().fill(Color.primary.opacity(0.12)))
            Text(text).foregroundStyle(.secondary)
        }
    }
}
