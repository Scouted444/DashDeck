package app.dashdeck.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.mutableStateMapOf
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import app.dashdeck.Http
import app.dashdeck.Images
import app.dashdeck.ThemeStore
import app.dashdeck.json
import kotlinx.coroutines.launch
import kotlinx.coroutines.coroutineScope
import kotlinx.serialization.Serializable
import java.net.URLEncoder
import kotlin.math.PI
import kotlin.math.atan
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.ln
import kotlin.math.pow
import kotlin.math.sinh
import kotlin.math.tan

/** Web-Mercator helpers (256px tiles). */
object Mercator {
    fun worldX(lon: Double, z: Int) = (lon + 180) / 360 * 256 * 2.0.pow(z)
    fun worldY(lat: Double, z: Int): Double {
        val r = Math.toRadians(lat)
        return (1 - ln(tan(r) + 1 / cos(r)) / PI) / 2 * 256 * 2.0.pow(z)
    }
    fun lon(x: Double, z: Int) = x / (256 * 2.0.pow(z)) * 360 - 180
    fun lat(y: Double, z: Int) = Math.toDegrees(atan(sinh(PI * (1 - 2 * y / (256 * 2.0.pow(z))))))
}

data class MapMarker(val lat: Double, val lon: Double, val color: Color)

/**
 * A simple slippy map drawn from CARTO/OpenStreetMap raster tiles.
 * [centerLat]/[centerLon] is the view center; drag to pan when [interactive].
 */
@Composable
fun OsmMap(
    centerLat: Double,
    centerLon: Double,
    zoom: Int,
    interactive: Boolean,
    modifier: Modifier = Modifier,
    you: Pair<Double, Double>? = centerLat to centerLon,
    markers: List<MapMarker> = emptyList(),
    onPan: (Double, Double) -> Unit = { _, _ -> }
) {
    val theme = ThemeStore.current
    val style = if (theme.dark) "dark_all" else "rastertiles/voyager"
    val tiles = remember(style) { mutableStateMapOf<String, ImageBitmap>() }
    val density = LocalDensity.current.density
    // Draw tiles at a comfortable size on high-density screens.
    val scale = density.coerceIn(1f, 2.5f)

    BoxWithConstraints(modifier.background(if (theme.dark) Color(0xFF1C2128) else Color(0xFFE9E5DC))) {
        val wPx = constraints.maxWidth.toFloat()
        val hPx = constraints.maxHeight.toFloat()
        val cx = Mercator.worldX(centerLon, zoom)
        val cy = Mercator.worldY(centerLat, zoom)
        val tileSize = 256 * scale
        val left = cx - wPx / 2 / scale
        val top = cy - hPx / 2 / scale
        val n = 2.0.pow(zoom).toInt()
        val x0 = floor(left / 256).toInt()
        val x1 = floor((left + wPx / scale) / 256).toInt()
        val y0 = floor(top / 256).toInt().coerceAtLeast(0)
        val y1 = floor((top + hPx / scale) / 256).toInt().coerceAtMost(n - 1)
        val needed = buildList {
            for (x in x0..x1) for (y in y0..y1) add(Triple(((x % n) + n) % n, y, x))
        }

        LaunchedEffect(needed.map { "${it.first}/${it.second}" }.toSet(), style, zoom) {
            coroutineScope {
                needed.forEach { (tx, ty, _) ->
                    val key = "$style/$zoom/$tx/$ty"
                    if (key !in tiles) launch {
                        val sub = "abcd"[(tx + ty) % 4]
                        Images.load("https://$sub.basemaps.cartocdn.com/$style/$zoom/$tx/$ty@2x.png")?.let { tiles[key] = it }
                    }
                }
            }
        }

        val drag = if (interactive) Modifier.pointerInput(zoom) {
            detectDragGestures { change, amount ->
                change.consume()
                val nx = Mercator.worldX(centerLon, zoom) - amount.x / scale
                val ny = Mercator.worldY(centerLat, zoom) - amount.y / scale
                onPan(Mercator.lat(ny, zoom), Mercator.lon(nx, zoom))
            }
        } else Modifier

        Canvas(Modifier.matchParentSize().then(drag)) {
            needed.forEach { (tx, ty, rawX) ->
                val img = tiles["$style/$zoom/$tx/$ty"] ?: return@forEach
                val dx = ((rawX * 256 - left) * scale).toFloat()
                val dy = ((ty * 256 - top) * scale).toFloat()
                drawImage(img, srcOffset = IntOffset.Zero, srcSize = IntSize(img.width, img.height),
                    dstOffset = IntOffset(dx.toInt(), dy.toInt()), dstSize = IntSize(tileSize.toInt() + 1, tileSize.toInt() + 1))
            }
            fun toScreen(lat: Double, lon: Double) = Offset(
                ((Mercator.worldX(lon, zoom) - left) * scale).toFloat(),
                ((Mercator.worldY(lat, zoom) - top) * scale).toFloat()
            )
            markers.forEach { m ->
                val p = toScreen(m.lat, m.lon)
                drawCircle(m.color, 11 * density, p)
                drawCircle(Color.White, 4.5f * density, p)
            }
            you?.let { (la, lo) ->
                val p = toScreen(la, lo)
                drawCircle(Color(0x400A84FF), 16 * density, p)
                drawCircle(Color.White, 8.5f * density, p)
                drawCircle(Color(0xFF0A84FF), 6.5f * density, p)
            }
        }

        Text(
            "© OpenStreetMap · © CARTO", fontSize = 9.sp, color = Color.White,
            modifier = Modifier.align(Alignment.BottomEnd).padding(4.dp).clip(RoundedCornerShape(4.dp))
                .background(Color.Black.copy(alpha = 0.45f)).padding(horizontal = 4.dp, vertical = 1.dp)
        )
    }
}

/** Place search with OpenStreetMap Nominatim. */
object PlaceSearch {
    @Serializable data class Place(val display_name: String, val lat: String, val lon: String)

    suspend fun search(q: String, nearLat: Double?, nearLon: Double?): List<Place> {
        val view = if (nearLat != null && nearLon != null)
            "&viewbox=${nearLon - 0.5},${nearLat + 0.5},${nearLon + 0.5},${nearLat - 0.5}" else ""
        val url = "https://nominatim.openstreetmap.org/search?format=json&limit=8$view&q=" + URLEncoder.encode(q, "UTF-8")
        val text = Http.getText(url) ?: return emptyList()
        return runCatching { json.decodeFromString(kotlinx.serialization.builtins.ListSerializer(Place.serializer()), text) }.getOrDefault(emptyList())
    }
}
