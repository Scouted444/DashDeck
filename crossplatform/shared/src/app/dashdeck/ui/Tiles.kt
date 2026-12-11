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

/** A tile card: label (or a retro title bar) on top, live content below. */
@Composable
fun TileCard(tile: DashTile, modifier: Modifier = Modifier) {
    val t = ThemeStore.current
    val shape = RoundedCornerShape(t.radius.dp)
    val bleed = tile.kind == AppKind.MAP || tile.kind == AppKind.PHOTOS
    Box(
        modifier.fillMaxSize()
            .then(if (t.retro && !t.bevel) Modifier.shadow(6.dp, shape) else Modifier)
            .clip(shape)
            .background(t.tile)
            .then(if (t.bevel) Modifier.bevel() else Modifier.border(if (t.retro) 1.5.dp else 1.dp, t.tileStroke, shape))
    ) {
        if (t.chrome != Chrome.NONE) {
            Column(Modifier.fillMaxSize().padding(if (t.bevel) 3.dp else 0.dp)) {
                RetroTitleBar(tile.kind, t)
                if (bleed) Box(Modifier.fillMaxSize()) { TileContent(tile) }
                else Box(Modifier.fillMaxSize().padding(12.dp), contentAlignment = Alignment.BottomStart) { TileContent(tile) }
            }
        } else if (bleed) {
            TileContent(tile)
            Row(
                Modifier.padding(10.dp).clip(CircleShape).background(Color.Black.copy(alpha = 0.5f))
                    .padding(horizontal = 10.dp, vertical = 5.dp),
                verticalAlignment = Alignment.CenterVertically
            ) { TileLabel(tile.kind, Color.White.copy(alpha = 0.85f)) }
        } else {
            Column(Modifier.fillMaxSize().padding(14.dp)) {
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
    }
}

/** Raised 3-D edge (95 / Platinum style). */
fun Modifier.bevel(): Modifier = drawWithContent {
    drawContent()
    val w = size.width
    val h = size.height
    val s = 2f * density
    drawLine(Color.White, Offset(s / 2, h), Offset(s / 2, s / 2), s)
    drawLine(Color.White, Offset(0f, s / 2), Offset(w, s / 2), s)
    drawLine(Color(0xFF808080), Offset(w - s / 2, 0f), Offset(w - s / 2, h), s)
    drawLine(Color(0xFF808080), Offset(0f, h - s / 2), Offset(w, h - s / 2), s)
    drawRect(Color.Black, style = androidx.compose.ui.graphics.drawscope.Stroke(1f))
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
                .padding(start = 5.dp, end = 3.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Icon(kind.icon, null, tint = white, modifier = Modifier.size(12.dp))
            Spacer(Modifier.width(4.dp))
            Text(kind.title, color = white, fontSize = 12.sp, fontWeight = FontWeight.Bold, modifier = Modifier.weight(1f))
            ClassicButton("_"); Spacer(Modifier.width(2.dp)); ClassicButton("×")
        }
        Chrome.XP -> Row(
            Modifier.fillMaxWidth().height(26.dp)
                .background(Brush.verticalGradient(listOf(Color(0xFF3D95FF), Color(0xFF0A5FEA), Color(0xFF0846C4))))
                .padding(horizontal = 7.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Icon(kind.icon, null, tint = white, modifier = Modifier.size(13.dp))
            Spacer(Modifier.width(6.dp))
            Text(kind.title, color = white, fontSize = 13.sp, fontWeight = FontWeight.Bold, modifier = Modifier.weight(1f))
            Box(
                Modifier.size(20.dp, 18.dp).clip(RoundedCornerShape(3.dp))
                    .background(Brush.verticalGradient(listOf(Color(0xFFE87C6A), Color(0xFFC4331B))))
                    .border(1.dp, white, RoundedCornerShape(3.dp)),
                contentAlignment = Alignment.Center
            ) { Text("×", color = white, fontSize = 13.sp, fontWeight = FontWeight.Black) }
        }
        Chrome.WIN7 -> Row(
            Modifier.fillMaxWidth().height(26.dp)
                .background(Brush.verticalGradient(listOf(Color.White.copy(alpha = 0.32f), Color.White.copy(alpha = 0.08f))))
                .padding(horizontal = 8.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Icon(kind.icon, null, tint = white, modifier = Modifier.size(13.dp))
            Spacer(Modifier.width(6.dp))
            Text(kind.title, color = white, fontSize = 12.sp, modifier = Modifier.weight(1f))
            Box(
                Modifier.size(34.dp, 17.dp).clip(RoundedCornerShape(3.dp))
                    .background(Brush.verticalGradient(listOf(Color(0xFFE8A093), Color(0xFFC6402B), Color(0xFFD86A52)))),
                contentAlignment = Alignment.Center
            ) { Text("×", color = white, fontSize = 12.sp, fontWeight = FontWeight.Bold) }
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
