package app.dashdeck

import androidx.compose.ui.graphics.ImageBitmap

enum class OS { ANDROID, WINDOWS }

/** A photo the platform can load (a MediaStore id on Android, a file path on Windows). */
data class PhotoRef(val id: String)

/** What each app (Android / Windows) provides to the shared code. */
interface PlatformApi {
    val os: OS
    val prefs: KeyValueStore

    /** Spotify Client ID baked into the build (may be blank). */
    val bakedSpotifyClientId: String

    fun openUrl(url: String)
    fun openDirections(lat: Double, lon: Double, label: String)
    fun decodeImage(bytes: ByteArray): ImageBitmap?

    /** Start GPS / IP location updates (feeds [LocationStore]). */
    fun startLocation()

    /** Recent photos, newest first. Empty if there's no access yet. */
    suspend fun listPhotos(limit: Int): List<PhotoRef>
    suspend fun loadPhoto(ref: PhotoRef, maxSize: Int): ImageBitmap?
    /** Asks for photo access if the platform needs it. */
    fun requestPhotoAccess()

    /** Spotify sign-in: the redirect URI for this platform. */
    val spotifyRedirectUri: String
    /** Opens [authorizeUrl] and suspends until Spotify redirects back. Returns the callback URL or null. */
    suspend fun spotifyAuthorize(authorizeUrl: String): String?

    /** Folder for DashDeck's own files (the custom wallpaper lives here). */
    val dataDir: java.io.File
    /** Lets the user pick an image file (e.g. a downloaded wallpaper). Returns its bytes, or null if cancelled. */
    suspend fun pickImage(): ByteArray?

    /** Pops a tile out into its own window (Windows). No-op where unsupported. */
    val supportsDeskTiles: Boolean get() = false
    fun popOut(kind: AppKind) {}
}

/** Simple string preferences (SharedPreferences on Android, java.util.prefs on Windows). */
interface KeyValueStore {
    fun getString(key: String): String?
    fun putString(key: String, value: String?)
}

object Platform {
    lateinit var api: PlatformApi
    val os: OS get() = api.os
    val isReady: Boolean get() = ::api.isInitialized
}
