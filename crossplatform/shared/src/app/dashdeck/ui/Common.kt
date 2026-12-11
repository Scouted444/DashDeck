package app.dashdeck.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CloudQueue
import androidx.compose.material.icons.filled.Explore
import androidx.compose.material.icons.filled.Map
import androidx.compose.material.icons.filled.MusicNote
import androidx.compose.material.icons.filled.Photo
import androidx.compose.material.icons.filled.Schedule
import androidx.compose.material.icons.filled.Speed
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.produceState
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.layout.Layout
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import app.dashdeck.AppKind
import app.dashdeck.DashTile
import app.dashdeck.Fmt
import app.dashdeck.ThemeStore
import kotlinx.coroutines.delay
import java.time.LocalDateTime
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin

val AppKind.icon: ImageVector
    get() = when (this) {
        AppKind.CLOCK -> Icons.Filled.Schedule
        AppKind.WEATHER -> Icons.Filled.CloudQueue
        AppKind.MAP -> Icons.Filled.Map
        AppKind.SPOTIFY -> Icons.Filled.MusicNote
        AppKind.PHOTOS -> Icons.Filled.Photo
        AppKind.SPEED -> Icons.Filled.Speed
        AppKind.COMPASS -> Icons.Filled.Explore
    }

/** The current time, ticking every [periodMs]. */
@Composable
fun rememberNow(periodMs: Long = 1000): LocalDateTime {
    val now by produceState(LocalDateTime.now()) {
        while (true) {
            value = LocalDateTime.now()
            delay(periodMs)
        }
    }
    return now
}

/**
 * Home-screen grid: SMALL = 1×1, WIDE = 2×1, LARGE = 2×2.
 * Tiles are packed in order into the first spot they fit, like widgets.
 */
@Composable
fun DashGrid(
    tiles: List<DashTile>,
    columns: Int,
    modifier: Modifier = Modifier,
    spacing: Dp = 12.dp,
    rowRatio: Float = 0.92f,
    content: @Composable (DashTile) -> Unit
) {
    Layout(content = { tiles.forEach { t -> Box { content(t) } } }, modifier = modifier) { measurables, constraints ->
        val cols = columns.coerceAtLeast(1)
        val width = constraints.maxWidth
        val sp = spacing.roundToPx()
        val cell = ((width - sp * (cols - 1)) / cols).coerceAtLeast(0)
        val rowH = (cell * rowRatio).toInt()
        val occupied = mutableListOf<BooleanArray>()
        val rects = tiles.map { t ->
            val w = min(t.size.cols, cols)
            val h = t.size.rows
            var row = 0
            var placed: IntArray? = null
            while (placed == null) {
                while (occupied.size < row + h) occupied.add(BooleanArray(cols))
                for (col in 0..(cols - w)) {
                    var free = true
                    for (r in row until row + h) for (c in col until col + w) if (occupied[r][c]) free = false
                    if (free) {
                        for (r in row until row + h) for (c in col until col + w) occupied[r][c] = true
                        placed = intArrayOf(col * (cell + sp), row * (rowH + sp), w * cell + (w - 1) * sp, h * rowH + (h - 1) * sp)
                        break
                    }
                }
                row++
            }
            placed!!
        }
        var rows = occupied.size
        while (rows > 0 && occupied[rows - 1].none { it }) rows--
        val height = if (rows == 0) 0 else rows * rowH + (rows - 1) * sp
        val placeables = measurables.mapIndexed { i, m -> m.measure(Constraints.fixed(rects[i][2], rects[i][3])) }
        layout(width, height) {
            placeables.forEachIndexed { i, p -> p.place(rects[i][0], rects[i][1]) }
        }
    }
}

/** Big number with a small unit next to it. */
@Composable
fun BigValue(value: String, unit: String = "", size: Int = 48, modifier: Modifier = Modifier) {
    val t = ThemeStore.current
    androidx.compose.foundation.layout.Row(modifier, verticalAlignment = Alignment.Bottom) {
        Text(value, color = t.ink, fontSize = size.sp, fontWeight = FontWeight.SemiBold, lineHeight = size.sp)
        if (unit.isNotEmpty()) Text(" $unit", color = t.subInk, fontSize = (size / 3.2).sp, fontWeight = FontWeight.SemiBold,
            modifier = Modifier.align(Alignment.Bottom))
    }
}

@Composable
fun Sub(text: String, modifier: Modifier = Modifier, size: Int = 13) {
    Text(text, color = ThemeStore.current.subInk, fontSize = size.sp, maxLines = 1, modifier = modifier)
}

@Composable
fun AnalogClock(time: LocalDateTime, modifier: Modifier = Modifier) {
    val t = ThemeStore.current
    Canvas(modifier) {
        val r = min(size.width, size.height) / 2
        val c = Offset(size.width / 2, size.height / 2)
        drawCircle(t.ink.copy(alpha = 0.06f), r, c)
        for (i in 0 until 60) {
            val a = i / 60.0 * 2 * PI
            val major = i % 5 == 0
            val inner = r * (if (major) 0.84f else 0.92f)
            drawLine(t.ink.copy(alpha = if (major) 0.9f else 0.3f),
                Offset(c.x + (sin(a) * inner).toFloat(), c.y - (cos(a) * inner).toFloat()),
                Offset(c.x + (sin(a) * r * 0.97f).toFloat(), c.y - (cos(a) * r * 0.97f).toFloat()),
                strokeWidth = if (major) 3f else 1f)
        }
        val s = time.second.toDouble()
        val m = time.minute + s / 60
        val h = (time.hour % 12) + m / 60
        fun hand(frac: Double, len: Float, w: Float, color: Color) {
            val a = frac * 2 * PI
            drawLine(color, c, Offset(c.x + (sin(a) * r * len).toFloat(), c.y - (cos(a) * r * len).toFloat()),
                strokeWidth = w, cap = StrokeCap.Round)
        }
        hand(h / 12, 0.5f, r * 0.07f, t.ink)
        hand(m / 60, 0.75f, r * 0.045f, t.ink)
        hand(s / 60, 0.86f, r * 0.018f, Color(0xFFFF9F0A))
        drawCircle(Color(0xFFFF9F0A), r * 0.06f, c)
    }
}

/** Arc speedometer. */
@Composable
fun Gauge(value: Double, max: Double, modifier: Modifier = Modifier, stroke: Dp = 16.dp) {
    val t = ThemeStore.current
    Canvas(modifier) {
        val d = min(size.width, size.height)
        val sw = stroke.toPx()
        val topLeft = Offset((size.width - d) / 2 + sw / 2, (size.height - d) / 2 + sw / 2)
        val arcSize = Size(d - sw, d - sw)
        drawArc(t.ink.copy(alpha = 0.1f), 135f, 270f, false, topLeft, arcSize, style = Stroke(sw, cap = StrokeCap.Round))
        val frac = (value / max).coerceIn(0.0, 1.0).toFloat()
        if (frac > 0f) drawArc(
            Brush.sweepGradient(listOf(Color(0xFF22E08A), Color(0xFFFFD23F), Color(0xFFFF3D77), Color(0xFF22E08A))),
            135f, 270f * frac, false, topLeft, arcSize, style = Stroke(sw, cap = StrokeCap.Round)
        )
    }
}

@Composable
fun CompassDial(heading: Double, modifier: Modifier = Modifier) {
    val t = ThemeStore.current
    Canvas(modifier) {
        val r = min(size.width, size.height) / 2
        val c = Offset(size.width / 2, size.height / 2)
        drawCircle(t.ink.copy(alpha = 0.06f), r, c)
        for (i in 0 until 72) {
            val a = (i * 5 - heading) / 180.0 * PI
            val major = i % 6 == 0
            val inner = r * (if (major) 0.82f else 0.9f)
            drawLine(t.ink.copy(alpha = if (major) 0.9f else 0.3f),
                Offset(c.x + (sin(a) * inner).toFloat(), c.y - (cos(a) * inner).toFloat()),
                Offset(c.x + (sin(a) * r * 0.97f).toFloat(), c.y - (cos(a) * r * 0.97f).toFloat()),
                strokeWidth = if (major) 3f else 1.2f)
        }
        // North marker
        val n = (-heading) / 180.0 * PI
        drawCircle(Color(0xFFFF453A), r * 0.06f, Offset(c.x + (sin(n) * r * 0.68f).toFloat(), c.y - (cos(n) * r * 0.68f).toFloat()))
        // Fixed pointer at the top
        drawLine(Color(0xFFFF9F0A), Offset(c.x, c.y - r * 0.55f), Offset(c.x, c.y - r * 0.2f), strokeWidth = r * 0.05f, cap = StrokeCap.Round)
    }
}

/** Square art image or a gradient placeholder. */
@Composable
fun ArtImage(image: ImageBitmap?, size: Dp, accent: Color, modifier: Modifier = Modifier) {
    val shape = RoundedCornerShape(size * 0.12f)
    Box(modifier.size(size).clip(shape), contentAlignment = Alignment.Center) {
        if (image != null) {
            Image(image, null, Modifier.fillMaxSize(), contentScale = ContentScale.Crop)
        } else {
            Box(Modifier.fillMaxSize().background(Brush.linearGradient(listOf(accent, accent.copy(alpha = 0.4f)))))
            Text("♪", color = Color.White, fontSize = (size.value * 0.4f).sp)
        }
    }
}

/** Rounded panel in the theme's tile color. */
@Composable
fun Panel(modifier: Modifier = Modifier, content: @Composable () -> Unit) {
    val t = ThemeStore.current
    val shape = RoundedCornerShape(20.dp)
    Box(modifier.clip(shape).background(t.tile).border(1.dp, t.tileStroke, shape)) { content() }
}

fun Fmt.clockParts(now: LocalDateTime) = time(now) to amPm(now)

@Composable
fun ColumnGap() = Column {}
