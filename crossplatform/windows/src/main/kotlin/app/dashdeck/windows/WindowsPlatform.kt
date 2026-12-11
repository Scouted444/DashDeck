package app.dashdeck.windows

import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.toComposeImageBitmap
import app.dashdeck.AppKind
import app.dashdeck.Http
import app.dashdeck.KeyValueStore
import app.dashdeck.LocationStore
import app.dashdeck.OS
import app.dashdeck.PhotoRef
import app.dashdeck.PlatformApi
import app.dashdeck.Settings
import app.dashdeck.appScope
import app.dashdeck.json
import com.sun.net.httpserver.HttpServer
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeoutOrNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import org.jetbrains.skia.Image
import org.jetbrains.skia.Rect
import org.jetbrains.skia.Surface
import java.awt.Desktop
import java.io.File
import java.net.InetSocketAddress
import java.net.URI
import java.nio.file.Files
import java.util.Properties
import kotlin.io.path.extension
import kotlin.io.path.isRegularFile
import kotlin.math.max

class WindowsPlatform : PlatformApi {
    override val os = OS.WINDOWS

    override suspend fun pickImage(): ByteArray? = withContext(Dispatchers.IO) {
        var picked: File? = null
        java.awt.EventQueue.invokeAndWait {
            val dialog = java.awt.FileDialog(null as java.awt.Frame?, "Choose a wallpaper", java.awt.FileDialog.LOAD)
            dialog.file = "*.jpg;*.jpeg;*.png;*.bmp;*.gif;*.webp"
            dialog.isVisible = true
            if (dialog.file != null) picked = File(dialog.directory, dialog.file)
            dialog.dispose()
        }
        picked?.takeIf { it.isFile }?.readBytes()
    }

    override val dataDir: File = File(System.getenv("APPDATA") ?: System.getProperty("user.home"), "DashDeck").apply { mkdirs() }

    /** Settings saved to %APPDATA%\DashDeck\settings.properties. */
    override val prefs: KeyValueStore = object : KeyValueStore {
        private val file = File(dataDir, "settings.properties")
        private val props = Properties().apply { if (file.exists()) file.inputStream().use { load(it) } }
        override fun getString(key: String): String? = synchronized(props) { props.getProperty(key) }
        override fun putString(key: String, value: String?) {
            synchronized(props) {
                if (value == null) props.remove(key) else props.setProperty(key, value)
                runCatching { file.outputStream().use { props.store(it, "DashDeck") } }
            }
        }
    }

    override val bakedSpotifyClientId: String = runCatching {
        Properties().apply {
            WindowsPlatform::class.java.classLoader.getResourceAsStream("dashdeck-config.properties")?.use { load(it) }
        }.getProperty("spotifyClientId") ?: ""
    }.getOrDefault("")

    override fun openUrl(url: String) {
        runCatching { Desktop.getDesktop().browse(URI(url)) }
            .onFailure { runCatching { Runtime.getRuntime().exec(arrayOf("rundll32", "url.dll,FileProtocolHandler", url)) } }
    }

    override fun openDirections(lat: Double, lon: Double, label: String) =
        openUrl("https://www.google.com/maps/dir/?api=1&destination=$lat,$lon")

    override fun decodeImage(bytes: ByteArray): ImageBitmap? =
        runCatching { Image.makeFromEncoded(bytes).toComposeImageBitmap() }.getOrNull()

    // MARK: Location — a chosen city, or approximate from your internet connection

    override fun startLocation() {
        val lat = Settings.cityLat
        val lon = Settings.cityLon
        if (Settings.cityName.isNotBlank() && lat != null && lon != null) {
            LocationStore.update(lat, lon, fromGps = false)
            return
        }
        appScope.launch {
            val fromIpApi = Http.getText("https://ipapi.co/json/")?.let { parseLatLon(it, "latitude", "longitude") }
            val loc = fromIpApi ?: Http.getText("https://ipwho.is/")?.let { parseLatLon(it, "latitude", "longitude") }
            loc?.let { (la, lo) -> LocationStore.update(la, lo, fromGps = false) }
        }
    }

    private fun parseLatLon(text: String, latKey: String, lonKey: String): Pair<Double, Double>? {
        val o = runCatching { json.parseToJsonElement(text) as? JsonObject }.getOrNull() ?: return null
        val la = (o[latKey] as? JsonPrimitive)?.content?.toDoubleOrNull() ?: return null
        val lo = (o[lonKey] as? JsonPrimitive)?.content?.toDoubleOrNull() ?: return null
        return la to lo
    }

    // MARK: Photos — your Pictures folder (and OneDrive Pictures)

    override fun requestPhotoAccess() {}

    override suspend fun listPhotos(limit: Int): List<PhotoRef> = withContext(Dispatchers.IO) {
        val home = System.getProperty("user.home")
        val roots = listOf(File(home, "Pictures"), File(home, "OneDrive/Pictures"), File(home, "OneDrive/Bilder"))
            .filter { it.isDirectory }
        val exts = setOf("jpg", "jpeg", "png", "webp", "bmp", "gif")
        roots.flatMap { root ->
            runCatching {
                Files.walk(root.toPath(), 5).use { s ->
                    s.filter { it.isRegularFile() && it.extension.lowercase() in exts }.limit(3000).toList()
                }
            }.getOrDefault(emptyList())
        }
            .sortedByDescending { runCatching { Files.getLastModifiedTime(it).toMillis() }.getOrDefault(0L) }
            .take(limit)
            .map { PhotoRef(it.toString()) }
    }

    override suspend fun loadPhoto(ref: PhotoRef, maxSize: Int): ImageBitmap? = withContext(Dispatchers.IO) {
        runCatching {
            val img = Image.makeFromEncoded(File(ref.id).readBytes())
            val scale = maxSize.toFloat() / max(img.width, img.height)
            if (scale >= 1f) return@runCatching img.toComposeImageBitmap()
            val w = (img.width * scale).toInt().coerceAtLeast(1)
            val h = (img.height * scale).toInt().coerceAtLeast(1)
            val surface = Surface.makeRasterN32Premul(w, h)
            surface.canvas.drawImageRect(img, Rect.makeWH(w.toFloat(), h.toFloat()))
            surface.makeImageSnapshot().toComposeImageBitmap()
        }.getOrNull()
    }

    // MARK: Spotify sign-in through the browser + a tiny local server

    override val spotifyRedirectUri = "http://127.0.0.1:8898/callback"

    override suspend fun spotifyAuthorize(authorizeUrl: String): String? {
        val result = CompletableDeferred<String?>()
        val server = runCatching { HttpServer.create(InetSocketAddress("127.0.0.1", 8898), 0) }.getOrNull() ?: return null
        server.createContext("/callback") { ex ->
            val page = """<html><body style="font-family:Segoe UI,sans-serif;background:#0b0c16;color:#fff;text-align:center;padding-top:80px">
                <h2>DashDeck is connected to Spotify ✓</h2><p>You can close this tab.</p></body></html>""".toByteArray()
            ex.responseHeaders.add("Content-Type", "text/html; charset=utf-8")
            ex.sendResponseHeaders(200, page.size.toLong())
            ex.responseBody.use { it.write(page) }
            result.complete("http://127.0.0.1:8898" + ex.requestURI.toString())
        }
        server.start()
        openUrl(authorizeUrl)
        val url = withTimeoutOrNull(5 * 60 * 1000) { result.await() }
        server.stop(1)
        return url
    }

    // MARK: Desk tiles

    override val supportsDeskTiles = true
    override fun popOut(kind: AppKind) = DeskTiles.open(kind)
}
