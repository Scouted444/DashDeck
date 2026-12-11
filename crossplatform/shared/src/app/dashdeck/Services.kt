package app.dashdeck

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.graphics.ImageBitmap
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import kotlinx.serialization.Serializable
import okhttp3.OkHttpClient
import okhttp3.Request
import java.time.LocalDateTime
import java.time.format.DateTimeFormatter
import java.util.concurrent.TimeUnit
import kotlin.math.max

val appScope = CoroutineScope(SupervisorJob() + Dispatchers.Default)

object Http {
    val client: OkHttpClient = OkHttpClient.Builder()
        .connectTimeout(15, TimeUnit.SECONDS)
        .readTimeout(20, TimeUnit.SECONDS)
        .build()

    /** GET a URL and return the body as text (null on failure). */
    suspend fun getText(url: String): String? = withContext(Dispatchers.IO) {
        runCatching {
            client.newCall(Request.Builder().url(url).header("User-Agent", "DashDeck/1.0 (github.com/Scouted444/DashDeck)").build())
                .execute().use { if (it.isSuccessful) it.body?.string() else null }
        }.getOrNull()
    }

    suspend fun getBytes(url: String): ByteArray? = withContext(Dispatchers.IO) {
        runCatching {
            client.newCall(Request.Builder().url(url).header("User-Agent", "DashDeck/1.0 (github.com/Scouted444/DashDeck)").build())
                .execute().use { if (it.isSuccessful) it.body?.bytes() else null }
        }.getOrNull()
    }
}

/** Remote images (album art, map tiles) with a small memory cache. */
object Images {
    private val cache = object : LinkedHashMap<String, ImageBitmap>(64, 0.75f, true) {
        override fun removeEldestEntry(eldest: MutableMap.MutableEntry<String, ImageBitmap>?) = size > 160
    }
    private val lock = Mutex()

    suspend fun load(url: String): ImageBitmap? {
        lock.withLock { cache[url] }?.let { return it }
        val bytes = Http.getBytes(url) ?: return null
        val img = withContext(Dispatchers.Default) { Platform.api.decodeImage(bytes) } ?: return null
        lock.withLock { cache[url] = img }
        return img
    }
}

// MARK: - Location

object LocationStore {
    var lat by mutableStateOf<Double?>(null)
        private set
    var lon by mutableStateOf<Double?>(null)
        private set
    var speedMps by mutableStateOf(0.0)
        private set
    var heading by mutableStateOf<Double?>(null)
        private set
    var hasGps by mutableStateOf(false)
        private set
    var maxSpeedMps by mutableStateOf(0.0)
        private set
    var tripMeters by mutableStateOf(0.0)
        private set

    private var lastLat: Double? = null
    private var lastLon: Double? = null

    val hasFix: Boolean get() = lat != null

    fun update(lat: Double, lon: Double, fromGps: Boolean, speed: Double? = null, accuracy: Float? = null) {
        if (fromGps && speed != null && (accuracy ?: 0f) < 50f) {
            val pl = lastLat; val po = lastLon
            if (pl != null && po != null && speed > 0.5) {
                val d = distanceMeters(pl, po, lat, lon)
                if (d > 3) tripMeters += d
            }
            lastLat = lat; lastLon = lon
            speedMps = max(0.0, speed)
            if (speed > maxSpeedMps) maxSpeedMps = speed
        }
        this.lat = lat
        this.lon = lon
        hasGps = hasGps || fromGps
        Weather.refreshIfNeeded()
    }

    fun updateHeading(deg: Double) { heading = deg }

    fun resetTrip() { tripMeters = 0.0; maxSpeedMps = 0.0; lastLat = null; lastLon = null }

    fun distanceMeters(a1: Double, o1: Double, a2: Double, o2: Double): Double {
        val r = 6371000.0
        val dLat = Math.toRadians(a2 - a1)
        val dLon = Math.toRadians(o2 - o1)
        val h = Math.sin(dLat / 2).let { it * it } +
            Math.cos(Math.toRadians(a1)) * Math.cos(Math.toRadians(a2)) * Math.sin(dLon / 2).let { it * it }
        return 2 * r * Math.asin(Math.sqrt(h))
    }
}

// MARK: - Weather (Open-Meteo, no key)

@Serializable
data class WeatherHour(val hour: String, val tempC: Double, val code: Int)

@Serializable
data class WeatherNow(
    val tempC: Double, val code: Int, val highC: Double, val lowC: Double, val windKmh: Double,
    val fetchedAt: Long, val hours: List<WeatherHour> = emptyList()
)

object Weather {
    var current by mutableStateOf(runCatching {
        Platform.api.prefs.getString("weather")?.let { json.decodeFromString(WeatherNow.serializer(), it) }
    }.getOrNull())
        private set
    var loading by mutableStateOf(false)
        private set

    private var lastFetch = 0L

    @Serializable private data class Resp(val current: Cur, val daily: Daily, val hourly: Hourly? = null)
    @Serializable private data class Cur(val time: String, val temperature_2m: Double, val weather_code: Int, val wind_speed_10m: Double)
    @Serializable private data class Daily(val temperature_2m_max: List<Double>, val temperature_2m_min: List<Double>)
    @Serializable private data class Hourly(val time: List<String>, val temperature_2m: List<Double>, val weather_code: List<Int>)

    fun refreshIfNeeded(force: Boolean = false) {
        val lat = LocationStore.lat ?: return
        val lon = LocationStore.lon ?: return
        val now = System.currentTimeMillis()
        if (!force && now - lastFetch < 10 * 60 * 1000) return
        lastFetch = now
        appScope.launch {
            loading = true
            val url = "https://api.open-meteo.com/v1/forecast?latitude=%.4f&longitude=%.4f".format(java.util.Locale.US, lat, lon) +
                "&current=temperature_2m,weather_code,wind_speed_10m&daily=temperature_2m_max,temperature_2m_min" +
                "&hourly=temperature_2m,weather_code&timezone=auto&forecast_days=2"
            val text = Http.getText(url)
            val r = text?.let { runCatching { json.decodeFromString(Resp.serializer(), it) }.getOrNull() }
            if (r != null) {
                val nowHour = r.current.time.take(13)
                val hours = r.hourly?.let { h ->
                    val start = h.time.indexOfFirst { it.take(13) > nowHour }
                    if (start < 0) emptyList() else (start until minOf(start + 6, h.time.size)).map {
                        WeatherHour(h.time[it].substring(11, 13), h.temperature_2m[it], h.weather_code[it])
                    }
                } ?: emptyList()
                val w = WeatherNow(r.current.temperature_2m, r.current.weather_code,
                    r.daily.temperature_2m_max.firstOrNull() ?: r.current.temperature_2m,
                    r.daily.temperature_2m_min.firstOrNull() ?: r.current.temperature_2m,
                    r.current.wind_speed_10m, System.currentTimeMillis(), hours)
                current = w
                Platform.api.prefs.putString("weather", json.encodeToString(WeatherNow.serializer(), w))
            }
            loading = false
        }
    }

    fun label(code: Int) = when (code) {
        0 -> "Clear"; 1 -> "Mostly Clear"; 2 -> "Partly Cloudy"; 3 -> "Overcast"
        45, 48 -> "Fog"; in 51..57 -> "Drizzle"; in 61..67 -> "Rain"; in 71..77 -> "Snow"
        in 80..82 -> "Showers"; 85, 86 -> "Snow Showers"; in 95..99 -> "Thunderstorms"; else -> "Cloudy"
    }

    /** Emoji glyph for a weather code (renders in color on both platforms). */
    fun emoji(code: Int) = when (code) {
        0 -> "☀️"; 1, 2 -> "⛅"; 3 -> "☁️"; 45, 48 -> "🌫️"; in 51..67 -> "🌧️"
        in 71..77, 85, 86 -> "🌨️"; in 80..82 -> "🌦️"; in 95..99 -> "⛈️"; else -> "☁️"
    }
}

// MARK: - Formatting

object Fmt {
    private val f12 = DateTimeFormatter.ofPattern("h:mm")
    private val f12s = DateTimeFormatter.ofPattern("h:mm:ss")
    private val f24 = DateTimeFormatter.ofPattern("HH:mm")
    private val f24s = DateTimeFormatter.ofPattern("HH:mm:ss")
    private val ampm = DateTimeFormatter.ofPattern("a")
    private val day = DateTimeFormatter.ofPattern("EEEE, MMM d")
    private val dayLong = DateTimeFormatter.ofPattern("EEEE, MMMM d")

    fun time(t: LocalDateTime, seconds: Boolean = false): String =
        (if (Settings.use24h) (if (seconds) f24s else f24) else (if (seconds) f12s else f12)).format(t)

    fun amPm(t: LocalDateTime): String = if (Settings.use24h) "" else ampm.format(t)
    fun day(t: LocalDateTime): String = day.format(t)
    fun dayLong(t: LocalDateTime): String = dayLong.format(t)

    fun temp(c: Double): String = "${Math.round(if (Settings.useFahrenheit) c * 9 / 5 + 32 else c)}°"
    fun speed(mps: Double): Long = Math.round(if (Settings.useMph) mps * 2.23694 else mps * 3.6)
    val speedUnit: String get() = if (Settings.useMph) "mph" else "km/h"
    fun distance(m: Double): String = if (Settings.useMph) "%.1f mi".format(m / 1609.344) else "%.1f km".format(m / 1000)

    fun cardinal(deg: Double): String {
        val dirs = listOf("N", "NE", "E", "SE", "S", "SW", "W", "NW")
        return dirs[(((deg % 360 + 360) % 360 + 22.5) / 45).toInt() % 8]
    }

    fun hourLabel(h: String): String {
        val n = h.toIntOrNull() ?: return h
        if (Settings.use24h) return "%02d".format(n)
        val hr = if (n % 12 == 0) 12 else n % 12
        return "$hr${if (n < 12) "AM" else "PM"}"
    }
}
