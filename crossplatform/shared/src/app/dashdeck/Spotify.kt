package app.dashdeck

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.graphics.ImageBitmap
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.put
import kotlinx.serialization.json.putJsonArray
import kotlinx.serialization.json.putJsonObject
import okhttp3.FormBody
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import java.net.URI
import java.net.URLDecoder
import java.net.URLEncoder
import java.security.MessageDigest
import java.security.SecureRandom
import java.util.Base64

/**
 * Spotify through its Web API (no SDK). Same setup as the iPhone version:
 * create an app at developer.spotify.com, add this platform's redirect URI,
 * paste the Client ID in Settings → Spotify. Playback control needs Premium.
 */
object Spotify {
    data class NowPlaying(
        val title: String, val artist: String, val uri: String, val artUrl: String?,
        val isPlaying: Boolean, val progressMs: Long, val durationMs: Long, val device: String?, val fetchedAt: Long
    )

    data class Playlist(val id: String, val name: String, val uri: String, val imageUrl: String?, val count: Int?)
    data class Track(val name: String, val artist: String, val uri: String, val imageUrl: String?)
    data class Device(val id: String, val name: String, val type: String, val active: Boolean)

    const val SCOPES = "user-read-playback-state user-modify-playback-state user-read-currently-playing " +
        "playlist-read-private playlist-read-collaborative user-library-read"

    var connected by mutableStateOf(Platform.api.prefs.getString("spotify.refresh") != null)
        private set
    var nowPlaying by mutableStateOf<NowPlaying?>(null)
        private set
    var art by mutableStateOf<ImageBitmap?>(null)
        private set
    var playlists by mutableStateOf<List<Playlist>>(emptyList())
        private set
    var liked by mutableStateOf<List<Track>>(emptyList())
        private set
    var devices by mutableStateOf<List<Device>>(emptyList())
        private set
    var error by mutableStateOf<String?>(null)
    var busy by mutableStateOf(false)
        private set

    /** Called whenever now-playing changes (Android Auto listens). */
    val listeners = mutableListOf<() -> Unit>()

    private var accessToken: String? = null
    private var expiresAt = 0L
    private val tokenLock = Mutex()
    private var poller: Job? = null
    private var lastArtUrl: String? = null

    var clientId: String
        get() = Platform.api.prefs.getString("spotify.clientId")?.takeIf { it.isNotBlank() } ?: Platform.api.bakedSpotifyClientId
        set(v) = Platform.api.prefs.putString("spotify.clientId", v.trim())

    // MARK: Sign in

    suspend fun connect() {
        if (clientId.isBlank()) { error = "Add your Spotify Client ID first."; return }
        error = null
        val verifier = randomString(64)
        val challenge = Base64.getUrlEncoder().withoutPadding()
            .encodeToString(MessageDigest.getInstance("SHA-256").digest(verifier.toByteArray()))
        val state = randomString(16)
        val url = "https://accounts.spotify.com/authorize?client_id=${enc(clientId)}&response_type=code" +
            "&redirect_uri=${enc(Platform.api.spotifyRedirectUri)}&code_challenge_method=S256" +
            "&code_challenge=$challenge&scope=${enc(SCOPES)}&state=$state"

        val callback = Platform.api.spotifyAuthorize(url) ?: return
        val params = query(callback)
        params["error"]?.let { error = if (it == "access_denied") "Spotify sign-in was cancelled." else "Spotify error: $it"; return }
        val code = params["code"]
        if (params["state"] != state || code == null) { error = "Spotify sign-in failed."; return }

        val ok = tokenRequest(mapOf(
            "grant_type" to "authorization_code", "code" to code,
            "redirect_uri" to Platform.api.spotifyRedirectUri, "client_id" to clientId, "code_verifier" to verifier
        ))
        if (ok) {
            connected = true
            start()
            loadLibrary()
        } else {
            error = "Spotify sign-in failed. Check the Client ID and redirect URI."
        }
    }

    fun disconnect() {
        poller?.cancel(); poller = null
        Platform.api.prefs.putString("spotify.refresh", null)
        accessToken = null
        connected = false
        nowPlaying = null; art = null; playlists = emptyList(); liked = emptyList(); devices = emptyList()
        notifyListeners()
    }

    // MARK: Polling

    fun start() {
        if (!connected || poller?.isActive == true) return
        poller = appScope.launch {
            while (isActive) {
                refresh()
                delay(4000)
            }
        }
    }

    suspend fun refresh() {
        if (!connected) return
        val (code, body) = api("GET", "/me/player?additional_types=episode") ?: return
        if (code == 204 || body.isBlank()) { setNow(null); return }
        if (code != 200) return
        val p = runCatching { json.decodeFromString(PlaybackDto.serializer(), body) }.getOrNull() ?: return
        val item = p.item ?: run { setNow(null); return }
        val images = item.album?.images ?: item.images ?: emptyList()
        val artUrl = (if (images.size > 1) images[1] else images.firstOrNull())?.url
        setNow(NowPlaying(
            item.name, item.artists?.joinToString(", ") { it.name } ?: item.show?.name ?: "", item.uri, artUrl,
            p.is_playing, p.progress_ms ?: 0, item.duration_ms ?: 0, p.device?.name, System.currentTimeMillis()
        ))
    }

    private suspend fun setNow(np: NowPlaying?) {
        val changed = np?.uri != nowPlaying?.uri || np?.isPlaying != nowPlaying?.isPlaying
        nowPlaying = np
        if (np?.artUrl != lastArtUrl) {
            lastArtUrl = np?.artUrl
            art = np?.artUrl?.let { Images.load(it) }
        }
        if (changed) notifyListeners()
    }

    private fun notifyListeners() = listeners.toList().forEach { runCatching { it() } }

    // MARK: Controls

    suspend fun togglePlay() {
        val np = nowPlaying
        if (np == null) { play(null); return }
        nowPlaying = np.copy(isPlaying = !np.isPlaying)
        api("PUT", if (np.isPlaying) "/me/player/pause" else "/me/player/play")
        refreshSoon()
    }

    suspend fun pause() { api("PUT", "/me/player/pause"); refreshSoon() }
    suspend fun resume() { api("PUT", "/me/player/play"); refreshSoon() }
    suspend fun next() { api("POST", "/me/player/next"); refreshSoon() }
    suspend fun previous() { api("POST", "/me/player/previous"); refreshSoon() }

    suspend fun playPlaylist(p: Playlist) = play(buildJsonObject { put("context_uri", p.uri) })

    suspend fun playTrack(t: Track, inList: List<Track>) {
        val i = inList.indexOf(t).coerceAtLeast(0)
        play(buildJsonObject {
            putJsonArray("uris") { inList.forEach { add(kotlinx.serialization.json.JsonPrimitive(it.uri)) } }
            putJsonObject("offset") { put("position", i) }
        })
    }

    suspend fun shuffleLiked() {
        api("PUT", "/me/player/shuffle?state=true")
        if (liked.isEmpty()) loadLiked()
        liked.randomOrNull()?.let { playTrack(it, liked) }
    }

    suspend fun transfer(d: Device) {
        api("PUT", "/me/player", buildJsonObject { putJsonArray("device_ids") { add(kotlinx.serialization.json.JsonPrimitive(d.id)) }; put("play", true) })
        refreshSoon(); loadDevices()
    }

    /** Starts playback; if Spotify has no active device, picks this one (or any) and retries. */
    private suspend fun play(body: JsonObject?) {
        error = null
        var r = api("PUT", "/me/player/play", body) ?: run { error = "Couldn't reach Spotify."; return }
        if (r.first == 404) {
            loadDevices()
            val prefer = if (Platform.os == OS.ANDROID) "smartphone" else "computer"
            val pick = devices.firstOrNull { it.type.equals(prefer, true) } ?: devices.firstOrNull()
            if (pick == null) { error = "Open the Spotify app once so it shows up as a device, then try again."; return }
            r = api("PUT", "/me/player/play?device_id=${enc(pick.id)}", body) ?: return
        }
        when {
            r.first == 403 -> error = "Spotify Premium is needed to control playback."
            r.first >= 400 -> error = "Spotify couldn't start playback (${r.first})."
        }
        refreshSoon()
    }

    private suspend fun refreshSoon() { delay(450); refresh() }

    // MARK: Library

    suspend fun loadLibrary() {
        busy = true
        loadPlaylists(); loadLiked(); loadDevices()
        busy = false
    }

    suspend fun loadPlaylists() {
        val (code, body) = api("GET", "/me/playlists?limit=50") ?: return
        if (code != 200) return
        val page = runCatching { json.decodeFromString(PlaylistPage.serializer(), body) }.getOrNull() ?: return
        playlists = page.items.filterNotNull().map {
            Playlist(it.id, it.name, it.uri, it.images?.firstOrNull()?.url, it.items?.total ?: it.tracks?.total)
        }
        notifyListeners()
    }

    suspend fun loadLiked() {
        val (code, body) = api("GET", "/me/tracks?limit=50") ?: return
        if (code != 200) return
        val page = runCatching { json.decodeFromString(SavedPage.serializer(), body) }.getOrNull() ?: return
        liked = page.items.mapNotNull { it.track ?: it.item }.map { t ->
            Track(t.name, t.artists?.joinToString(", ") { it.name } ?: "", t.uri, t.album?.images?.lastOrNull()?.url)
        }
        notifyListeners()
    }

    suspend fun loadDevices() {
        val (code, body) = api("GET", "/me/player/devices") ?: return
        if (code != 200) return
        val r = runCatching { json.decodeFromString(DevicesDto.serializer(), body) }.getOrNull() ?: return
        devices = r.devices.mapNotNull { d -> d.id?.let { Device(it, d.name, d.type ?: "", d.is_active ?: false) } }
    }

    // MARK: Networking

    private suspend fun token(): String? = tokenLock.withLock {
        accessToken?.takeIf { System.currentTimeMillis() < expiresAt }?.let { return it }
        val refresh = Platform.api.prefs.getString("spotify.refresh") ?: return null
        if (!tokenRequest(mapOf("grant_type" to "refresh_token", "refresh_token" to refresh, "client_id" to clientId))) {
            // Revoked or expired: sign out.
            disconnect()
            error = "Spotify signed out. Connect again in Settings."
            return null
        }
        accessToken
    }

    private suspend fun tokenRequest(form: Map<String, String>): Boolean = withContext(Dispatchers.IO) {
        runCatching {
            val body = FormBody.Builder().apply { form.forEach { (k, v) -> add(k, v) } }.build()
            Http.client.newCall(Request.Builder().url("https://accounts.spotify.com/api/token").post(body).build()).execute().use { r ->
                if (!r.isSuccessful) return@use false
                val t = json.decodeFromString(TokenDto.serializer(), r.body?.string() ?: return@use false)
                accessToken = t.access_token
                expiresAt = System.currentTimeMillis() + (t.expires_in - 60) * 1000L
                t.refresh_token?.let { Platform.api.prefs.putString("spotify.refresh", it) }
                true
            }
        }.getOrDefault(false)
    }

    /** Returns (status, body) or null on network failure / signed out. */
    private suspend fun api(method: String, path: String, body: JsonObject? = null): Pair<Int, String>? {
        val t = token() ?: return null
        return withContext(Dispatchers.IO) {
            runCatching {
                val rb = when {
                    body != null -> body.toString().toRequestBody("application/json".toMediaType())
                    method == "GET" -> null
                    else -> ByteArray(0).toRequestBody(null)
                }
                val req = Request.Builder().url("https://api.spotify.com/v1$path")
                    .header("Authorization", "Bearer $t")
                    .method(method, rb)
                    .build()
                Http.client.newCall(req).execute().use { r ->
                    if (r.code == 401) accessToken = null
                    r.code to (r.body?.string() ?: "")
                }
            }.getOrNull()
        }
    }

    // MARK: Helpers

    private fun enc(s: String) = URLEncoder.encode(s, "UTF-8").replace("+", "%20")

    private fun query(url: String): Map<String, String> {
        val q = runCatching { URI(url).rawQuery }.getOrNull() ?: url.substringAfter('?', "")
        return q.split('&').filter { '=' in it }.associate {
            URLDecoder.decode(it.substringBefore('='), "UTF-8") to URLDecoder.decode(it.substringAfter('='), "UTF-8")
        }
    }

    private fun randomString(n: Int): String {
        val chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~"
        val rnd = SecureRandom()
        return (1..n).map { chars[rnd.nextInt(chars.length)] }.joinToString("")
    }

    // MARK: API shapes

    @Serializable private data class TokenDto(val access_token: String, val expires_in: Int, val refresh_token: String? = null)
    @Serializable private data class ImageDto(val url: String)
    @Serializable private data class NameDto(val name: String)
    @Serializable private data class AlbumDto(val images: List<ImageDto>? = null)
    @Serializable private data class ItemDto(
        val name: String, val uri: String, val duration_ms: Long? = null, val artists: List<NameDto>? = null,
        val album: AlbumDto? = null, val show: NameDto? = null, val images: List<ImageDto>? = null
    )
    @Serializable private data class DeviceDto(val id: String? = null, val name: String, val type: String? = null, val is_active: Boolean? = null)
    @Serializable private data class PlaybackDto(val is_playing: Boolean, val progress_ms: Long? = null, val item: ItemDto? = null, val device: DeviceDto? = null)
    @Serializable private data class DevicesDto(val devices: List<DeviceDto>)
    @Serializable private data class TotalDto(val total: Int? = null)
    @Serializable private data class PlaylistDto(
        val id: String, val name: String, val uri: String, val images: List<ImageDto>? = null,
        val items: TotalDto? = null, val tracks: TotalDto? = null
    )
    @Serializable private data class PlaylistPage(val items: List<PlaylistDto?>)
    @Serializable private data class SavedDto(val track: ItemDto? = null, val item: ItemDto? = null)
    @Serializable private data class SavedPage(val items: List<SavedDto>)
}
