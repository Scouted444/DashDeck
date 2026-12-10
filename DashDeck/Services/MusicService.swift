import MediaPlayer
import Observation

/// Plays songs from the user's Music library inside DashDeck, so the app shows
/// up as the "Now Playing" app on the phone and in CarPlay.
@Observable
final class MusicService {
    static let shared = MusicService()

    @ObservationIgnored let player = MPMusicPlayerController.applicationQueuePlayer

    var nowPlaying: MPMediaItem?
    var isPlaying = false
    var authorized = MPMediaLibrary.authorizationStatus() == .authorized

    init() {
        player.beginGeneratingPlaybackNotifications()
        let nc = NotificationCenter.default
        nc.addObserver(forName: .MPMusicPlayerControllerNowPlayingItemDidChange, object: player, queue: .main) { [weak self] _ in
            self?.sync()
        }
        nc.addObserver(forName: .MPMusicPlayerControllerPlaybackStateDidChange, object: player, queue: .main) { [weak self] _ in
            self?.sync()
        }
        sync()
    }

    func sync() {
        nowPlaying = player.nowPlayingItem
        isPlaying = player.playbackState == .playing
    }

    func requestAccess() {
        MPMediaLibrary.requestAuthorization { status in
            DispatchQueue.main.async { self.authorized = (status == .authorized) }
        }
    }

    // MARK: Controls
    func togglePlay() { isPlaying ? player.pause() : player.play() }
    func next() { player.skipToNextItem() }
    func previous() {
        if player.currentPlaybackTime > 3 { player.skipToBeginning() } else { player.skipToPreviousItem() }
    }

    func play(_ items: [MPMediaItem], startAt: MPMediaItem? = nil, shuffle: Bool = false) {
        guard !items.isEmpty else { return }
        player.setQueue(with: MPMediaItemCollection(items: items))
        player.shuffleMode = shuffle ? .songs : .off
        if let startAt { player.nowPlayingItem = startAt }
        player.prepareToPlay()
        player.play()
    }

    // MARK: Library
    var playlists: [MPMediaPlaylist] {
        guard authorized else { return [] }
        return (MPMediaQuery.playlists().collections as? [MPMediaPlaylist]) ?? []
    }

    var songs: [MPMediaItem] {
        guard authorized else { return [] }
        return MPMediaQuery.songs().items ?? []
    }

    func artwork(_ item: MPMediaItem?, size: CGFloat) -> UIImage? {
        item?.artwork?.image(at: CGSize(width: size, height: size))
    }
}
