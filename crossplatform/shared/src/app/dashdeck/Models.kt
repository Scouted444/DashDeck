package app.dashdeck

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.graphics.Color
import kotlinx.serialization.Serializable
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json

val json = Json { ignoreUnknownKeys = true; explicitNulls = false; encodeDefaults = true }

@Serializable
enum class AppKind(val title: String, val blurb: String, val tint: Long) {
    CLOCK("Clock", "Big digital and analog clock", 0xFFFF9F0A),
    WEATHER("Weather", "Conditions and the next few hours", 0xFF5AC8FA),
    MAP("Maps", "Map, place search, directions", 0xFF30D158),
    SPOTIFY("Spotify", "Control Spotify, playlists, liked songs", 0xFF1ED760),
    PHOTOS("Photos", "Slideshow of your photos", 0xFFFFD60A),
    SPEED("Speed", "GPS speedometer, max speed, trip", 0xFFFF453A),
    COMPASS("Compass", "Heading and direction", 0xFF7B7BFF);

    val color: Color get() = Color(tint)

    /** Windows PCs have no GPS or compass. */
    val isAvailable: Boolean
        get() = Platform.os == OS.ANDROID || (this != SPEED && this != COMPASS)

    val defaultSize: TileSize
        get() = when (this) {
            CLOCK, SPOTIFY, PHOTOS -> TileSize.WIDE
            MAP -> TileSize.LARGE
            else -> TileSize.SMALL
        }

    companion object {
        val available: List<AppKind> get() = entries.filter { it.isAvailable }
    }
}

@Serializable
enum class TileSize(val label: String, val cols: Int, val rows: Int) {
    SMALL("Small", 1, 1), WIDE("Wide", 2, 1), LARGE("Large", 2, 2)
}

@Serializable
data class DashTile(val kind: AppKind, val size: TileSize)

/** Which tiles are on the dashboard, their sizes and order. Saved automatically. */
object DashboardStore {
    private const val KEY = "tiles.v1"

    var tiles by mutableStateOf(load())
        private set

    val visibleTiles: List<DashTile> get() = tiles.filter { it.kind.isAvailable }

    private fun defaultLayout(): List<DashTile> = if (Platform.os == OS.ANDROID) listOf(
        DashTile(AppKind.CLOCK, TileSize.WIDE),
        DashTile(AppKind.WEATHER, TileSize.SMALL),
        DashTile(AppKind.SPEED, TileSize.SMALL),
        DashTile(AppKind.MAP, TileSize.LARGE),
        DashTile(AppKind.SPOTIFY, TileSize.WIDE),
        DashTile(AppKind.PHOTOS, TileSize.WIDE)
    ) else listOf(
        DashTile(AppKind.CLOCK, TileSize.WIDE),
        DashTile(AppKind.WEATHER, TileSize.WIDE),
        DashTile(AppKind.MAP, TileSize.LARGE),
        DashTile(AppKind.SPOTIFY, TileSize.WIDE),
        DashTile(AppKind.PHOTOS, TileSize.LARGE)
    )

    private fun load(): List<DashTile> {
        val raw = Platform.api.prefs.getString(KEY) ?: return defaultLayout()
        return runCatching { json.decodeFromString<List<DashTile>>(raw) }.getOrElse { defaultLayout() }
    }

    private fun save(list: List<DashTile>) {
        tiles = list
        Platform.api.prefs.putString(KEY, json.encodeToString(list))
    }

    fun isInstalled(k: AppKind) = tiles.any { it.kind == k }
    fun sizeOf(k: AppKind): TileSize? = tiles.firstOrNull { it.kind == k }?.size

    fun add(k: AppKind, size: TileSize = k.defaultSize) {
        if (isInstalled(k)) setSize(k, size) else save(tiles + DashTile(k, size))
    }

    fun remove(k: AppKind) = save(tiles.filterNot { it.kind == k })
    fun setSize(k: AppKind, s: TileSize) = save(tiles.map { if (it.kind == k) it.copy(size = s) else it })

    /** Moves a tile one step earlier (-1) or later (+1). */
    fun move(k: AppKind, by: Int) {
        val i = tiles.indexOfFirst { it.kind == k }
        val j = i + by
        if (i < 0 || j !in tiles.indices) return
        val list = tiles.toMutableList()
        val t = list.removeAt(i)
        list.add(j, t)
        save(list)
    }

    fun reset() = save(defaultLayout())
}

/** User settings. */
object Settings {
    var useMph by mutableStateOf(get("useMph", "true") == "true")
        private set
    var useFahrenheit by mutableStateOf(get("useF", "true") == "true")
        private set
    var use24h by mutableStateOf(get("use24h", "false") == "true")
        private set
    /** Windows: city chosen for weather ("" = automatic from IP). */
    var cityName by mutableStateOf(get("cityName", ""))
        private set
    var cityLat by mutableStateOf(get("cityLat", "").toDoubleOrNull())
        private set
    var cityLon by mutableStateOf(get("cityLon", "").toDoubleOrNull())
        private set

    private fun get(k: String, d: String) = Platform.api.prefs.getString(k) ?: d
    private fun put(k: String, v: String) = Platform.api.prefs.putString(k, v)

    fun setMph(v: Boolean) { useMph = v; put("useMph", v.toString()) }
    fun setFahrenheit(v: Boolean) { useFahrenheit = v; put("useF", v.toString()) }
    fun set24h(v: Boolean) { use24h = v; put("use24h", v.toString()) }

    fun setCity(name: String, lat: Double?, lon: Double?) {
        cityName = name; cityLat = lat; cityLon = lon
        put("cityName", name); put("cityLat", lat?.toString() ?: ""); put("cityLon", lon?.toString() ?: "")
        if (lat != null && lon != null) LocationStore.update(lat, lon, fromGps = false)
    }
}
