package app.dashdeck.android

import android.net.Uri
import android.os.Handler
import android.os.Looper
import androidx.media3.common.MediaItem
import androidx.media3.common.MediaMetadata
import androidx.media3.common.Player
import androidx.media3.common.SimpleBasePlayer
import androidx.media3.common.SimpleBasePlayer.MediaItemData
import androidx.media3.common.SimpleBasePlayer.State
import androidx.media3.common.util.UnstableApi
import androidx.media3.session.LibraryResult
import androidx.media3.session.MediaLibraryService
import androidx.media3.session.MediaLibraryService.LibraryParams
import androidx.media3.session.MediaLibraryService.MediaLibrarySession
import androidx.media3.session.MediaSession
import com.google.common.collect.ImmutableList
import com.google.common.util.concurrent.Futures
import com.google.common.util.concurrent.ListenableFuture
import app.dashdeck.Fmt
import app.dashdeck.LocationStore
import app.dashdeck.Platform
import app.dashdeck.Spotify
import app.dashdeck.Weather
import app.dashdeck.appScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.guava.future
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import java.time.LocalDateTime

/**
 * DashDeck in Android Auto, as a media app (the kind Android Auto allows for
 * sideloaded apps when "Unknown sources" is on).
 *
 * Browse tabs: Dash (time, speed, weather, heading, what's playing),
 * Liked Songs and Playlists. The car's Now Playing screen and its play/pause/skip
 * buttons control Spotify through the Web API (Spotify keeps playing the audio).
 */
@UnstableApi
class DashAutoService : MediaLibraryService() {
    private var session: MediaLibrarySession? = null
    private lateinit var player: SpotifyRemotePlayer
    private val main = Handler(Looper.getMainLooper())
    private val spotifyListener: () -> Unit = {
        main.post {
            player.refresh()
            session?.notifyChildrenChanged(DASH, 8, null)
            session?.notifyChildrenChanged(PLAYLISTS, Spotify.playlists.size, null)
            session?.notifyChildrenChanged(LIKED, Spotify.liked.size + 1, null)
        }
    }
    private var ticker: Job? = null

    override fun onCreate() {
        super.onCreate()
        val platform = DashApplication.ensurePlatform(this)
        player = SpotifyRemotePlayer(Looper.getMainLooper())
        session = MediaLibrarySession.Builder(this, player, LibraryCallback()).build()
        Spotify.listeners += spotifyListener
        Spotify.start()
        if (platform.hasLocationPermission()) Platform.api.startLocation()
        appScope.launch { if (Spotify.connected && Spotify.playlists.isEmpty()) Spotify.loadLibrary() }
        // Keep the Dash tab (clock, speed, weather) fresh while Android Auto is connected.
        ticker = appScope.launch {
            while (isActive) {
                delay(15_000)
                main.post { session?.notifyChildrenChanged(DASH, 8, null) }
            }
        }
    }

    override fun onGetSession(controllerInfo: MediaSession.ControllerInfo): MediaLibrarySession? = session

    override fun onDestroy() {
        ticker?.cancel()
        Spotify.listeners -= spotifyListener
        session?.release()
        session = null
        player.release()
        super.onDestroy()
    }

    // MARK: Browse tree

    private inner class LibraryCallback : MediaLibrarySession.Callback {
        override fun onGetLibraryRoot(
            session: MediaLibrarySession, browser: MediaSession.ControllerInfo, params: LibraryParams?
        ): ListenableFuture<LibraryResult<MediaItem>> =
            Futures.immediateFuture(LibraryResult.ofItem(folder(ROOT, "DashDeck"), params))

        override fun onGetItem(
            session: MediaLibrarySession, browser: MediaSession.ControllerInfo, mediaId: String
        ): ListenableFuture<LibraryResult<MediaItem>> =
            Futures.immediateFuture(LibraryResult.ofItem(itemFor(mediaId), null))

        override fun onGetChildren(
            session: MediaLibrarySession, browser: MediaSession.ControllerInfo, parentId: String,
            page: Int, pageSize: Int, params: LibraryParams?
        ): ListenableFuture<LibraryResult<ImmutableList<MediaItem>>> = appScope.future {
            if (Spotify.connected && parentId != DASH && parentId != ROOT && Spotify.playlists.isEmpty() && Spotify.liked.isEmpty()) {
                Spotify.loadLibrary()
            }
            LibraryResult.ofItemList(ImmutableList.copyOf(children(parentId)), params)
        }

        override fun onAddMediaItems(
            mediaSession: MediaSession, controller: MediaSession.ControllerInfo, mediaItems: MutableList<MediaItem>
        ): ListenableFuture<MutableList<MediaItem>> =
            Futures.immediateFuture(mediaItems.map { itemFor(it.mediaId) }.toMutableList())
    }

    private fun children(parentId: String): List<MediaItem> = when (parentId) {
        ROOT -> buildList {
            add(folder(DASH, "Dash"))
            if (Spotify.connected) {
                add(folder(LIKED, "Liked Songs"))
                add(folder(PLAYLISTS, "Playlists"))
            }
        }
        DASH -> dashItems()
        LIKED -> listOf(playable(SHUFFLE, "Shuffle Liked Songs", "${Spotify.liked.size} recent likes", null)) +
            Spotify.liked.map { playable("$LIKED_PREFIX${it.uri}", it.name, it.artist, it.imageUrl) }
        PLAYLISTS -> Spotify.playlists.map {
            playable("$PLAYLIST_PREFIX${it.uri}", it.name, it.count?.let { n -> "$n songs" } ?: "Playlist", it.imageUrl)
        }
        else -> emptyList()
    }

    private fun dashItems(): List<MediaItem> {
        val now = LocalDateTime.now()
        val items = mutableListOf<MediaItem>()
        val np = Spotify.nowPlaying
        if (np != null) items += playable(NOW, np.title, "Spotify · ${np.artist}", np.artUrl)
        else if (!Spotify.connected) items += info("Connect Spotify on your phone", "DashDeck → Settings → Spotify")
        items += info("${Fmt.time(now)} ${Fmt.amPm(now)}".trim(), Fmt.dayLong(now))
        if (LocationStore.hasGps) items += info("${Fmt.speed(LocationStore.speedMps)} ${Fmt.speedUnit}",
            "Trip ${Fmt.distance(LocationStore.tripMeters)} · Max ${Fmt.speed(LocationStore.maxSpeedMps)} ${Fmt.speedUnit}")
        Weather.current?.let { w ->
            items += info("${Fmt.temp(w.tempC)} · ${Weather.label(w.code)}", "H ${Fmt.temp(w.highC)}  L ${Fmt.temp(w.lowC)}")
        }
        LocationStore.heading?.let { h -> items += info("Heading ${Fmt.cardinal(h)}", "${h.toInt()}°") }
        return items
    }

    private fun itemFor(mediaId: String): MediaItem = when {
        mediaId == ROOT -> folder(ROOT, "DashDeck")
        mediaId == DASH || mediaId == LIKED || mediaId == PLAYLISTS -> children(ROOT).firstOrNull { it.mediaId == mediaId } ?: folder(mediaId, mediaId)
        mediaId.startsWith(PLAYLIST_PREFIX) -> Spotify.playlists.firstOrNull { "$PLAYLIST_PREFIX${it.uri}" == mediaId }
            ?.let { playable(mediaId, it.name, "Playlist", it.imageUrl) } ?: playable(mediaId, "Playlist", "", null)
        mediaId.startsWith(LIKED_PREFIX) -> Spotify.liked.firstOrNull { "$LIKED_PREFIX${it.uri}" == mediaId }
            ?.let { playable(mediaId, it.name, it.artist, it.imageUrl) } ?: playable(mediaId, "Song", "", null)
        else -> playable(mediaId, "DashDeck", "", null)
    }

    private fun folder(id: String, title: String) = MediaItem.Builder().setMediaId(id).setMediaMetadata(
        MediaMetadata.Builder().setTitle(title).setIsBrowsable(true).setIsPlayable(false)
            .setMediaType(MediaMetadata.MEDIA_TYPE_FOLDER_MIXED).build()
    ).build()

    private fun playable(id: String, title: String, subtitle: String, art: String?) = MediaItem.Builder().setMediaId(id).setMediaMetadata(
        MediaMetadata.Builder().setTitle(title).setArtist(subtitle).setSubtitle(subtitle)
            .setArtworkUri(art?.let { Uri.parse(it) })
            .setIsBrowsable(false).setIsPlayable(true)
            .setMediaType(MediaMetadata.MEDIA_TYPE_MUSIC).build()
    ).build()

    /** Dash rows: tapping them just toggles play/pause. */
    private fun info(title: String, subtitle: String) = playable("$INFO_PREFIX$title", title, subtitle, null)

    companion object {
        const val ROOT = "root"
        const val DASH = "dash"
        const val LIKED = "liked"
        const val PLAYLISTS = "playlists"
        const val SHUFFLE = "shuffle"
        const val NOW = "now"
        const val PLAYLIST_PREFIX = "playlist:"
        const val LIKED_PREFIX = "track:"
        const val INFO_PREFIX = "info:"
    }
}

/**
 * A Media3 player that mirrors Spotify's state (from the Web API) so Android Auto's
 * Now Playing screen shows the song and its buttons control Spotify.
 */
@UnstableApi
class SpotifyRemotePlayer(looper: Looper) : SimpleBasePlayer(looper) {

    fun refresh() = invalidateState()

    override fun getState(): State {
        val commands = Player.Commands.Builder().addAll(
            Player.COMMAND_PLAY_PAUSE, Player.COMMAND_PREPARE, Player.COMMAND_STOP,
            Player.COMMAND_SEEK_TO_NEXT, Player.COMMAND_SEEK_TO_PREVIOUS,
            Player.COMMAND_SEEK_TO_NEXT_MEDIA_ITEM, Player.COMMAND_SEEK_TO_PREVIOUS_MEDIA_ITEM,
            Player.COMMAND_GET_CURRENT_MEDIA_ITEM, Player.COMMAND_GET_TIMELINE, Player.COMMAND_GET_METADATA,
            Player.COMMAND_SET_MEDIA_ITEM, Player.COMMAND_CHANGE_MEDIA_ITEMS
        ).build()
        val builder = State.Builder().setAvailableCommands(commands)
        val np = Spotify.nowPlaying ?: return builder
            .setPlaylist(ImmutableList.of())
            .setPlaybackState(Player.STATE_IDLE)
            .setPlayWhenReady(false, Player.PLAY_WHEN_READY_CHANGE_REASON_USER_REQUEST)
            .build()

        val item = MediaItem.Builder().setMediaId(np.uri).setMediaMetadata(
            MediaMetadata.Builder().setTitle(np.title).setArtist(np.artist)
                .setArtworkUri(np.artUrl?.let { Uri.parse(it) })
                .setIsPlayable(true).setIsBrowsable(false).build()
        ).build()
        val elapsed = if (np.isPlaying) System.currentTimeMillis() - np.fetchedAt else 0L
        val data = MediaItemData.Builder(np.uri)
            .setMediaItem(item)
            .setDurationUs(if (np.durationMs > 0) np.durationMs * 1000 else androidx.media3.common.C.TIME_UNSET)
            .setIsSeekable(false)
            .build()
        return builder
            .setPlaylist(ImmutableList.of(data))
            .setCurrentMediaItemIndex(0)
            .setPlaybackState(Player.STATE_READY)
            .setPlayWhenReady(np.isPlaying, Player.PLAY_WHEN_READY_CHANGE_REASON_USER_REQUEST)
            .setContentPositionMs(minOf(np.progressMs + elapsed, maxOf(np.durationMs, 0L)))
            .build()
    }

    override fun handleSetPlayWhenReady(playWhenReady: Boolean): ListenableFuture<*> = appScope.future {
        if (playWhenReady) Spotify.resume() else Spotify.pause()
    }

    override fun handlePrepare(): ListenableFuture<*> = Futures.immediateVoidFuture()

    override fun handleStop(): ListenableFuture<*> = appScope.future { Spotify.pause() }

    override fun handleSeek(mediaItemIndex: Int, positionMs: Long, seekCommand: Int): ListenableFuture<*> = appScope.future {
        when (seekCommand) {
            Player.COMMAND_SEEK_TO_NEXT, Player.COMMAND_SEEK_TO_NEXT_MEDIA_ITEM -> Spotify.next()
            Player.COMMAND_SEEK_TO_PREVIOUS, Player.COMMAND_SEEK_TO_PREVIOUS_MEDIA_ITEM -> Spotify.previous()
            else -> Unit
        }
    }

    /** Tapping something in Android Auto's browse tabs lands here. */
    override fun handleSetMediaItems(mediaItems: MutableList<MediaItem>, startIndex: Int, startPositionMs: Long): ListenableFuture<*> =
        appScope.future {
            val id = mediaItems.getOrNull(if (startIndex in mediaItems.indices) startIndex else 0)?.mediaId ?: return@future
            when {
                id == DashAutoService.SHUFFLE -> Spotify.shuffleLiked()
                id.startsWith(DashAutoService.PLAYLIST_PREFIX) ->
                    Spotify.playlists.firstOrNull { it.uri == id.removePrefix(DashAutoService.PLAYLIST_PREFIX) }?.let { Spotify.playPlaylist(it) }
                id.startsWith(DashAutoService.LIKED_PREFIX) ->
                    Spotify.liked.firstOrNull { it.uri == id.removePrefix(DashAutoService.LIKED_PREFIX) }?.let { Spotify.playTrack(it, Spotify.liked) }
                else -> Spotify.togglePlay()
            }
        }
}
