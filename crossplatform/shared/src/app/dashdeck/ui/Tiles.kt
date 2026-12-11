package app.dashdeck.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Pause
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material.icons.filled.SkipNext
import androidx.compose.material.icons.filled.SkipPrevious
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import app.dashdeck.Chrome
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import app.dashdeck.AppKind
import app.dashdeck.DashTile
import app.dashdeck.Fmt
import app.dashdeck.LocationStore
import app.dashdeck.Platform
import app.dashdeck.PhotoRef
import app.dashdeck.Spotify
import app.dashdeck.ThemeStore
import app.dashdeck.TileSize
import app.dashdeck.Weather
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

/** A tile card: label (or a retro title bar / full window) on top, live content below. */
@Composable
fun TileCard(tile: DashTile, modifier: Modifier = Modifier) {
    val t = ThemeStore.current
    val shape = RoundedCornerShape(t.radius.dp)
    val bleed = tile.kind == AppKind.MAP || tile.kind == AppKind.PHOTOS
    val framed = t.chrome == Chrome.WIN95 || t.chrome == Chrome.XP || t.chrome == Chrome.WIN7

    @Composable
    fun AppBody(m: Modifier) {
        if (bleed) Box(m) { TileContent(tile) }
        else Box(m.padding(10.dp), contentAlignment = Alignment.BottomStart) { TileContent(tile) }
    }

    Box(
        modifier.fillMaxSize()
            .then(if (t.retro && !t.bevel && t.chrome != Chrome.WIN95) Modifier.shadow(6.dp, shape) else Modifier)
            .clip(shape)
            .then(
                when {
                    framed -> Modifier.retroFrame(t.chrome)
                    else -> Modifier.background(t.tile)
                }
            )
            .then(
                when {
                    framed && t.chrome == Chrome.WIN7 -> Modifier.border(1.dp, Color.Black.copy(alpha = 0.7f), shape)
                    framed -> Modifier
                    t.bevel -> Modifier.bevel()
                    else -> Modifier.border(if (t.retro) 1.5.dp else 1.dp, t.tileStroke, shape)
                }
            )
    ) {
        when {
            framed && t.chrome == Chrome.WIN95 -> Column(Modifier.fillMaxSize().padding(4.dp)) {
                RetroTitleBar(tile.kind, t)
                Spacer(Modifier.height(2.dp))
                AppBody(Modifier.fillMaxSize().background(Color(0xFFC0C0C0)))
            }
            framed && t.chrome == Chrome.XP -> Column(Modifier.fillMaxSize()) {
                RetroTitleBar(tile.kind, t)
                AppBody(Modifier.fillMaxSize().padding(start = 3.dp, end = 3.dp, bottom = 3.dp).background(t.tile))
            }
            framed -> Column(Modifier.fillMaxSize()) { // Windows 7
                Box(Modifier.padding(horizontal = 4.dp)) { RetroTitleBar(tile.kind, t) }
                AppBody(
                    Modifier.fillMaxSize().padding(start = 6.dp, end = 6.dp, bottom = 6.dp)
                        .border(1.dp, Color.White.copy(alpha = 0.6f)).padding(1.dp)
                        .border(1.dp, Color.Black.copy(alpha = 0.7f)).background(t.tile)
                )
            }
            t.chrome != Chrome.NONE -> Column(Modifier.fillMaxSize().padding(if (t.bevel) 3.dp else 0.dp)) {
                RetroTitleBar(tile.kind, t)
                AppBody(Modifier.fillMaxSize())
            }
            bleed -> {
                TileContent(tile)
                Row(
                    Modifier.padding(10.dp).clip(CircleShape).background(Color.Black.copy(alpha = 0.5f))
                        .padding(horizontal = 10.dp, vertical = 5.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) { TileLabel(tile.kind, Color.White.copy(alpha = 0.85f)) }
            }
            else -> Column(Modifier.fillMaxSize().padding(14.dp)) {
                TileLabel(tile.kind, t.subInk)
                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.BottomStart) { TileContent(tile) }
            }
        }
        if (t.gloss) {
            Box(
                Modifier.fillMaxWidth().fillMaxHeight(0.45f).padding(2.dp)
                    .clip(RoundedCornerShape(topStart = t.radius.dp, topEnd = t.radius.dp, bottomStart = (t.radius * 2).dp, bottomEnd = (t.radius * 2).dp))
                    .background(Brush.verticalGradient(listOf(Color.White.copy(alpha = 0.4f), Color.White.copy(alpha = 0.06f))))
            )
        }
        if (t.aeroGlass) AeroGlass(shape)
    }
}

/** Frutiger Aero glass (makeaero window-glass recipe, MIT). */
@Composable
private fun AeroGlass(shape: RoundedCornerShape) {
    Box(
        Modifier.fillMaxSize()
            .background(Brush.linearGradient(
                0.26f to Color.Transparent, 0.42f to Color.White.copy(alpha = 0.32f),
                0.5f to Color.White.copy(alpha = 0.05f), 0.64f to Color.Transparent,
                start = Offset(0f, 0f), end = Offset(Float.POSITIVE_INFINITY, Float.POSITIVE_INFINITY)
            ))
            .background(Brush.verticalGradient(
                0f to Color.White.copy(alpha = 0.68f), 0.42f to Color.White.copy(alpha = 0.2f), 0.54f to Color.Transparent
            ))
            .background(Brush.verticalGradient(listOf(Color.White.copy(alpha = 0.12f), Color.Black.copy(alpha = 0.12f))))
            .padding(1.dp)
            .border(1.dp, Color.White.copy(alpha = 0.95f), shape)
    )
}

/** Window frames for 95 (98.css), XP (XP.css) and 7 (7.css) — all MIT-licensed remakes. */
fun Modifier.retroFrame(chrome: Chrome): Modifier = when (chrome) {
    Chrome.WIN95 -> background(Color(0xFFC0C0C0)).bevel()
    Chrome.XP -> background(Color(0xFF0855DD)).drawWithContent {
        drawContent()
        val w = size.width; val h = size.height
        listOf(Triple(0.5f, 0xFF0831D9, 0xFF00138C), Triple(1.5f, 0xFF166AEE, 0xFF001EA0), Triple(2.5f, 0xFF0855DD, 0xFF003BDA)).forEach { (i, tl, br) ->
            val p = i * density
            drawLine(Color(tl), Offset(p, h - p), Offset(p, p), density)
            drawLine(Color(tl), Offset(p, p), Offset(w - p, p), density)
            drawLine(Color(br), Offset(w - p, p), Offset(w - p, h - p), density)
            drawLine(Color(br), Offset(p, h - p), Offset(w - p, h - p), density)
        }
    }
    Chrome.WIN7 -> background(Color(0xFF4580C4))
        .background(Brush.horizontalGradient(listOf(Color.White.copy(alpha = 0.4f), Color.Black.copy(alpha = 0.1f), Color.White.copy(alpha = 0.2f))))
        .background(Brush.linearGradient(0f to Color.White.copy(alpha = 0.33f), 0.18f to Color.White.copy(alpha = 0.33f), 0.27f to Color.Transparent,
            start = Offset(0f, 0f), end = Offset(Float.POSITIVE_INFINITY, Float.POSITIVE_INFINITY)))
        .background(Brush.verticalGradient(0.2f to Color.Transparent, 0.4f to Color.White.copy(alpha = 0.35f), 0.41f to Color.Transparent))
    else -> this
}

/** Pixel-art title-bar buttons from XP.css / 98.css (MIT), drawn crisp. */
object ChromeImages {
    private val cache = mutableMapOf<String, ImageBitmap?>()
    fun get(name: String): ImageBitmap? = cache.getOrPut(name) {
        runCatching {
            ChromeImages::class.java.classLoader?.getResourceAsStream("chrome/$name.png")?.use { it.readBytes() }
                ?.let { app.dashdeck.Platform.api.decodeImage(it) }
        }.getOrNull()
    }
}

@Composable
private fun PixelImage(name: String, size: androidx.compose.ui.unit.Dp) {
    ChromeImages.get(name)?.let {
        androidx.compose.foundation.Image(it, null, Modifier.size(size), filterQuality = androidx.compose.ui.graphics.FilterQuality.None)
    }
}

/** Raised 3-D edge using 98.css's four-color border (MIT): outer #dfdfdf/#0a0a0a, inner #fff/#808080. */
fun Modifier.bevel(button: Boolean = false): Modifier = drawWithContent {
    drawContent()
    val w = size.width
    val h = size.height
    val d = density
    fun edge(i: Float, tl: Color, br: Color) {
        val p = i * d
        drawLine(tl, Offset(p, h - p), Offset(p, p), d)
        drawLine(tl, Offset(p, p), Offset(w - p, p), d)
        drawLine(br, Offset(w - p, p), Offset(w - p, h - p), d)
        drawLine(br, Offset(p, h - p), Offset(w - p, h - p), d)
    }
    edge(0.5f, if (button) Color.White else Color(0xFFDFDFDF), Color(0xFF0A0A0A))
    edge(1.5f, if (button) Color(0xFFDFDFDF) else Color.White, Color(0xFF808080))
}

/** Era-inspired title bars for the retro themes. */
@Composable
fun RetroTitleBar(kind: AppKind, t: app.dashdeck.DashTheme) {
    val white = Color.White
    when (t.chrome) {
        Chrome.NONE -> Unit
        Chrome.WIN95 -> Row(
            Modifier.fillMaxWidth().height(20.dp)
                .background(Brush.horizontalGradient(listOf(Color(0xFF000080), Color(0xFF1084D0))))
                .padding(start = 4.dp, end = 2.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Icon(kind.icon, null, tint = white, modifier = Modifier.size(12.dp))
            Spacer(Modifier.width(4.dp))
            Text(kind.title, color = white, fontSize = 12.sp, fontWeight = FontWeight.Bold, modifier = Modifier.weight(1f))
            Win98Button("w98-minimize"); Win98Button("w98-maximize"); Spacer(Modifier.width(2.dp)); Win98Button("w98-close")
        }
        Chrome.XP -> Row(
            Modifier.fillMaxWidth().height(26.dp)
                .clip(RoundedCornerShape(topStart = 8.dp, topEnd = 7.dp))
                .background(Brush.verticalGradient(
                    0f to Color(0xFF0997FF), 0.08f to Color(0xFF0053EE), 0.4f to Color(0xFF0050EE), 0.88f to Color(0xFF0066FF),
                    0.93f to Color(0xFF0066FF), 0.95f to Color(0xFF005BFF), 0.96f to Color(0xFF003DD7), 1f to Color(0xFF003DD7)
                ))
                .padding(start = 6.dp, end = 4.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Icon(kind.icon, null, tint = white, modifier = Modifier.size(13.dp))
            Spacer(Modifier.width(5.dp))
            Text(kind.title, color = white, fontSize = 13.sp, fontWeight = FontWeight.Bold, modifier = Modifier.weight(1f),
                style = androidx.compose.ui.text.TextStyle(shadow = androidx.compose.ui.graphics.Shadow(Color(0xFF0F1089), Offset(1.5f, 1.5f), 0f)))
            PixelImage("xp-minimize", 19.dp); Spacer(Modifier.width(2.dp))
            PixelImage("xp-maximize", 19.dp); Spacer(Modifier.width(2.dp))
            PixelImage("xp-close", 19.dp)
        }
        Chrome.WIN7 -> Row(
            Modifier.fillMaxWidth().height(24.dp).padding(horizontal = 2.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Icon(kind.icon, null, tint = Color.Black.copy(alpha = 0.75f), modifier = Modifier.size(13.dp))
            Spacer(Modifier.width(6.dp))
            Text(kind.title, color = Color.Black, fontSize = 12.sp, modifier = Modifier.weight(1f),
                style = androidx.compose.ui.text.TextStyle(shadow = androidx.compose.ui.graphics.Shadow(Color.White, Offset.Zero, 10f)))
            Row(
                Modifier.align(Alignment.Top).clip(RoundedCornerShape(bottomStart = 5.dp, bottomEnd = 5.dp))
                    .border(1.dp, Color.Black.copy(alpha = 0.3f), RoundedCornerShape(bottomStart = 5.dp, bottomEnd = 5.dp))
            ) {
                Win7Caption("–", false); Win7Caption("▢", false); Win7Caption("✕", true)
            }
        }
        Chrome.AQUA -> Box(
            Modifier.fillMaxWidth().height(22.dp)
                .background(Brush.verticalGradient(listOf(Color(0xFFF2F2F2), Color(0xFFC9C9C9))))
                .padding(horizontal = 8.dp),
            contentAlignment = Alignment.Center
        ) {
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                listOf(Color(0xFFFF5F57), Color(0xFFFEBC2E), Color(0xFF28C840)).forEach { c ->
                    Box(Modifier.size(12.dp).clip(CircleShape).background(Brush.radialGradient(listOf(c.copy(alpha = 0.6f), c))))
                }
            }
            Text(kind.title, color = Color.Black.copy(alpha = 0.75f), fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
        }
        Chrome.PLATINUM -> Row(
            Modifier.fillMaxWidth().height(20.dp).background(Color(0xFFDDDDDD)).padding(horizontal = 5.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Box(Modifier.size(11.dp).background(Color(0xFFDDDDDD)).bevel())
            Stripes(Modifier.weight(1f))
            Text(kind.title, color = Color.Black, fontSize = 12.sp, fontWeight = FontWeight.Bold, modifier = Modifier.padding(horizontal = 6.dp))
            Stripes(Modifier.weight(1f))
            Box(Modifier.size(11.dp).background(Color(0xFFDDDDDD)).bevel())
        }
        Chrome.TERMINAL -> Row(
            Modifier.fillMaxWidth().height(24.dp).drawWithContent {
                drawContent()
                drawLine(t.accent.copy(alpha = 0.5f), Offset(0f, size.height - 1), Offset(size.width, size.height - 1), 1f * density)
            }.padding(horizontal = 10.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Text("> ${kind.title.lowercase()}_", color = t.accent, fontSize = 12.sp, fontWeight = FontWeight.SemiBold, modifier = Modifier.weight(1f))
            Text("[x]", color = t.accent.copy(alpha = 0.7f), fontSize = 11.sp)
        }
        Chrome.FLUENT -> Row(
            Modifier.fillMaxWidth().height(28.dp).padding(horizontal = 10.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Icon(kind.icon, null, tint = kind.color, modifier = Modifier.size(12.dp))
            Spacer(Modifier.width(8.dp))
            Text(kind.title, color = t.subInk, fontSize = 12.sp, modifier = Modifier.weight(1f))
            Text("—   ▢   ✕", color = t.subInk, fontSize = 10.sp)
        }
    }
}

@Composable
private fun Win98Button(glyph: String) {
    Box(Modifier.size(16.dp, 14.dp).background(Color(0xFFC0C0C0)).bevel(button = true), contentAlignment = Alignment.Center) {
        ChromeImages.get(glyph)?.let {
            androidx.compose.foundation.Image(it, null, Modifier.size((it.width / 3).dp, (it.height / 3).dp),
                filterQuality = androidx.compose.ui.graphics.FilterQuality.None)
        }
    }
}

/** 7.css caption buttons: glassy gradient; close is red (#e0a197 → #cf796a → #d54f36). */
@Composable
private fun Win7Caption(label: String, close: Boolean) {
    Box(
        Modifier.size(if (close) 40.dp else 24.dp, 17.dp)
            .background(
                if (close) Brush.verticalGradient(0f to Color(0xE5E0A197), 0.25f to Color(0xFFCF796A), 0.5f to Color(0xFFCF796A), 0.5f to Color(0xFFD54F36), 1f to Color(0xFFD54F36))
                else Brush.verticalGradient(0f to Color.White.copy(alpha = 0.5f), 0.45f to Color.White.copy(alpha = 0.3f), 0.5f to Color.Black.copy(alpha = 0.1f),
                    0.75f to Color.Black.copy(alpha = 0.1f), 1f to Color.White.copy(alpha = 0.5f))
            )
            .border(0.5.dp, Color.White.copy(alpha = 0.65f)),
        contentAlignment = Alignment.Center
    ) { Text(label, color = Color.White, fontSize = if (close) 11.sp else 9.sp, fontWeight = FontWeight.Bold) }
}

@Composable
private fun ClassicButton(label: String) {
    Box(Modifier.size(15.dp, 13.dp).background(Color(0xFFC0C0C0)).bevel(), contentAlignment = Alignment.Center) {
        Text(label, color = Color.Black, fontSize = 9.sp, fontWeight = FontWeight.Black, lineHeight = 9.sp)
    }
}

@Composable
private fun Stripes(modifier: Modifier) {
    Column(modifier.padding(horizontal = 4.dp), verticalArrangement = Arrangement.spacedBy(1.dp)) {
        repeat(6) { Box(Modifier.fillMaxWidth().height(1.dp).background(Color(0xFF888888))) }
    }
}

@Composable
private fun TileLabel(kind: AppKind, color: Color) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        Icon(kind.icon, null, tint = kind.color, modifier = Modifier.size(14.dp))
        Spacer(Modifier.width(5.dp))
        Text(kind.title, color = color, fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
    }
}

@Composable
fun TileContent(tile: DashTile) {
    when (tile.kind) {
        AppKind.CLOCK -> ClockTile(tile.size)
        AppKind.WEATHER -> WeatherTile(tile.size)
        AppKind.MAP -> MapTile(tile.size)
        AppKind.SPOTIFY -> SpotifyTile(tile.size)
        AppKind.PHOTOS -> PhotosTile(tile.size)
        AppKind.SPEED -> SpeedTile(tile.size)
        AppKind.COMPASS -> CompassTile(tile.size)
    }
}

// MARK: - Clock

@Composable
private fun ClockTile(size: TileSize) {
    val now = rememberNow()
    when (size) {
        TileSize.SMALL -> Column {
            BigValue(Fmt.time(now), Fmt.amPm(now), 40)
            Sub(Fmt.day(now))
        }
        TileSize.WIDE -> Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.Bottom) {
            Column(Modifier.weight(1f)) {
                BigValue(Fmt.time(now), Fmt.amPm(now), 54)
                Sub(Fmt.day(now), size = 14)
            }
            AnalogClock(now, Modifier.size(84.dp))
        }
        TileSize.LARGE -> Column(Modifier.fillMaxSize()) {
            Box(Modifier.weight(1f).fillMaxWidth(), contentAlignment = Alignment.Center) {
                AnalogClock(now, Modifier.fillMaxHeight().aspectRatio(1f).padding(6.dp))
            }
            BigValue(Fmt.time(now), Fmt.amPm(now), 40)
            Sub(Fmt.day(now))
        }
    }
}

// MARK: - Weather

@Composable
private fun WeatherTile(size: TileSize) {
    val w = Weather.current
    if (w == null) {
        Column(Modifier.fillMaxSize(), verticalArrangement = Arrangement.Center, horizontalAlignment = Alignment.CenterHorizontally) {
            Sub(if (LocationStore.hasFix) "Loading weather…" else "Waiting for location…")
        }
        return
    }
    val now = @Composable { big: Int ->
        Column {
            Row(verticalAlignment = Alignment.CenterVertically) {
                BigValue(Fmt.temp(w.tempC), "", big)
                Spacer(Modifier.width(8.dp))
                Text(Weather.emoji(w.code), fontSize = (big * 0.55).sp)
            }
            Sub("${Weather.label(w.code)} · H ${Fmt.temp(w.highC)} L ${Fmt.temp(w.lowC)}")
        }
    }
    when (size) {
        TileSize.SMALL -> now(42)
        TileSize.WIDE -> Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.Bottom) {
            Box(Modifier.weight(1f)) { now(50) }
            HourStrip(w.hours.take(3))
        }
        TileSize.LARGE -> Column(Modifier.fillMaxSize()) {
            Box(Modifier.weight(1f), contentAlignment = Alignment.BottomStart) { now(62) }
            Spacer(Modifier.height(10.dp))
            Panel(Modifier.fillMaxWidth()) {
                Box(Modifier.padding(10.dp).fillMaxWidth(), contentAlignment = Alignment.Center) { HourStrip(w.hours.take(5)) }
            }
        }
    }
}

@Composable
fun HourStrip(hours: List<app.dashdeck.WeatherHour>) {
    Row(horizontalArrangement = Arrangement.spacedBy(14.dp)) {
        hours.forEach { h ->
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                Sub(Fmt.hourLabel(h.hour), size = 11)
                Text(Weather.emoji(h.code), fontSize = 16.sp)
                Text(Fmt.temp(h.tempC), color = ThemeStore.current.ink, fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
            }
        }
    }
}

// MARK: - Map

@Composable
private fun MapTile(size: TileSize) {
    val lat = LocationStore.lat
    val lon = LocationStore.lon
    if (lat == null || lon == null) {
        Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) { Sub("Waiting for location…") }
    } else {
        OsmMap(lat, lon, zoom = if (size == TileSize.LARGE) 15 else 14, interactive = false, modifier = Modifier.fillMaxSize())
    }
}

// MARK: - Spotify

@Composable
private fun SpotifyTile(size: TileSize) {
    val scope = rememberCoroutineScope()
    if (!Spotify.connected) {
        Column {
            Text("Connect Spotify", color = ThemeStore.current.ink, fontSize = 16.sp, fontWeight = FontWeight.SemiBold)
            Sub("Tap to set up")
        }
        return
    }
    val np = Spotify.nowPlaying
    NowPlayingLayout(
        size = size,
        title = np?.title ?: "Nothing playing",
        subtitle = np?.artist ?: "Tap to pick a playlist",
        art = Spotify.art,
        playing = np?.isPlaying ?: false,
        accent = AppKind.SPOTIFY.color,
        onPrev = { scope.launch { Spotify.previous() } },
        onToggle = { scope.launch { Spotify.togglePlay() } },
        onNext = { scope.launch { Spotify.next() } }
    )
}

@Composable
fun NowPlayingLayout(
    size: TileSize, title: String, subtitle: String, art: ImageBitmap?, playing: Boolean, accent: Color,
    onPrev: () -> Unit, onToggle: () -> Unit, onNext: () -> Unit
) {
    val t = ThemeStore.current
    @Composable
    fun Controls(big: Int) = Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(18.dp)) {
        Icon(Icons.Filled.SkipPrevious, "Previous", tint = t.ink, modifier = Modifier.size((big * 0.6).dp).clip(CircleShape).clickable { onPrev() })
        Box(Modifier.size(big.dp).clip(CircleShape).background(t.ink).clickable { onToggle() }, contentAlignment = Alignment.Center) {
            Icon(if (playing) Icons.Filled.Pause else Icons.Filled.PlayArrow, "Play/Pause", tint = t.bgBottom, modifier = Modifier.size((big * 0.6).dp))
        }
        Icon(Icons.Filled.SkipNext, "Next", tint = t.ink, modifier = Modifier.size((big * 0.6).dp).clip(CircleShape).clickable { onNext() })
    }
    when (size) {
        TileSize.SMALL -> Column(Modifier.fillMaxSize()) {
            Row(Modifier.fillMaxWidth()) {
                ArtImage(art, 50.dp, accent)
                Spacer(Modifier.weight(1f))
                Box(Modifier.size(36.dp).clip(CircleShape).background(t.ink).clickable { onToggle() }, contentAlignment = Alignment.Center) {
                    Icon(if (playing) Icons.Filled.Pause else Icons.Filled.PlayArrow, null, tint = t.bgBottom)
                }
            }
            Spacer(Modifier.weight(1f))
            Text(title, color = t.ink, fontSize = 14.sp, fontWeight = FontWeight.SemiBold, maxLines = 1, overflow = TextOverflow.Ellipsis)
            Sub(subtitle, size = 12)
        }
        TileSize.WIDE -> Row(Modifier.fillMaxSize(), verticalAlignment = Alignment.CenterVertically) {
            ArtImage(art, 88.dp, accent)
            Spacer(Modifier.width(14.dp))
            Column(Modifier.weight(1f)) {
                Text(title, color = t.ink, fontSize = 17.sp, fontWeight = FontWeight.SemiBold, maxLines = 2, overflow = TextOverflow.Ellipsis)
                Sub(subtitle, size = 14)
                Spacer(Modifier.height(10.dp))
                Controls(38)
            }
        }
        TileSize.LARGE -> Column(Modifier.fillMaxSize(), horizontalAlignment = Alignment.CenterHorizontally) {
            BoxWithConstraints(Modifier.weight(1f).fillMaxWidth(), contentAlignment = Alignment.Center) {
                ArtImage(art, minOf(maxWidth, maxHeight), accent)
            }
            Spacer(Modifier.height(8.dp))
            Text(title, color = t.ink, fontSize = 16.sp, fontWeight = FontWeight.SemiBold, maxLines = 1, overflow = TextOverflow.Ellipsis)
            Sub(subtitle, size = 13)
            Spacer(Modifier.height(8.dp))
            Controls(44)
        }
    }
}

// MARK: - Photos

@Composable
private fun PhotosTile(size: TileSize) {
    var photos by remember { mutableStateOf<List<PhotoRef>>(emptyList()) }
    var image by remember { mutableStateOf<ImageBitmap?>(null) }
    LaunchedEffect(Unit) { photos = Platform.api.listPhotos(60) }
    LaunchedEffect(photos) {
        if (photos.isEmpty()) return@LaunchedEffect
        var i = 0
        while (true) {
            image = Platform.api.loadPhoto(photos[i % photos.size], if (size == TileSize.SMALL) 500 else 1000) ?: image
            i++
            delay(6000)
        }
    }
    val img = image
    if (img == null) {
        Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
            Sub(if (photos.isEmpty()) "Tap to set up Photos" else "Loading…")
        }
    } else {
        androidx.compose.foundation.Image(img, null, Modifier.fillMaxSize(), contentScale = androidx.compose.ui.layout.ContentScale.Crop)
    }
}

// MARK: - Speed

@Composable
private fun SpeedTile(size: TileSize) {
    val v = Fmt.speed(LocationStore.speedMps)
    when (size) {
        TileSize.SMALL -> Column {
            BigValue("$v", Fmt.speedUnit, 52)
            if (!LocationStore.hasGps) Sub("Waiting for GPS…", size = 12)
        }
        TileSize.WIDE -> Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.Bottom) {
            BigValue("$v", Fmt.speedUnit, 58, Modifier.weight(1f))
            Column(horizontalAlignment = Alignment.End) {
                Sub("MAX", size = 10); StatText("${Fmt.speed(LocationStore.maxSpeedMps)} ${Fmt.speedUnit}")
                Sub("TRIP", size = 10); StatText(Fmt.distance(LocationStore.tripMeters))
            }
        }
        TileSize.LARGE -> Column(Modifier.fillMaxSize()) {
            Box(Modifier.weight(1f).fillMaxWidth(), contentAlignment = Alignment.Center) {
                Gauge(LocationStore.speedMps * (if (app.dashdeck.Settings.useMph) 2.23694 else 3.6),
                    if (app.dashdeck.Settings.useMph) 120.0 else 200.0, Modifier.fillMaxSize())
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Text("$v", color = ThemeStore.current.ink, fontSize = 52.sp, fontWeight = FontWeight.Bold)
                    Sub(Fmt.speedUnit)
                }
            }
            Row(Modifier.fillMaxWidth()) {
                Column(Modifier.weight(1f)) { Sub("MAX", size = 10); StatText("${Fmt.speed(LocationStore.maxSpeedMps)} ${Fmt.speedUnit}") }
                Column(horizontalAlignment = Alignment.End) { Sub("TRIP", size = 10); StatText(Fmt.distance(LocationStore.tripMeters)) }
            }
        }
    }
}

@Composable
private fun StatText(s: String) = Text(s, color = ThemeStore.current.ink, fontSize = 15.sp, fontWeight = FontWeight.SemiBold)

// MARK: - Compass

@Composable
private fun CompassTile(size: TileSize) {
    val h = LocationStore.heading
    if (size == TileSize.LARGE) {
        Column(Modifier.fillMaxSize(), horizontalAlignment = Alignment.CenterHorizontally) {
            CompassDial(h ?: 0.0, Modifier.weight(1f).aspectRatio(1f))
            Text(h?.let { "${it.toInt()}° ${Fmt.cardinal(it)}" } ?: "No heading yet", color = ThemeStore.current.ink, fontWeight = FontWeight.SemiBold)
        }
    } else {
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.Bottom) {
            Column(Modifier.weight(1f)) {
                Text(h?.let { Fmt.cardinal(it) } ?: "—", color = ThemeStore.current.ink, fontSize = 46.sp, fontWeight = FontWeight.Bold)
                Sub(h?.let { "${it.toInt()}°" } ?: "No heading")
            }
            CompassDial(h ?: 0.0, Modifier.size(if (size == TileSize.WIDE) 80.dp else 56.dp))
        }
    }
}
