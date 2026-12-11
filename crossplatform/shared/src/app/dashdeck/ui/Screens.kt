package app.dashdeck.ui

import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.Navigation
import androidx.compose.material.icons.filled.MyLocation
import androidx.compose.material.icons.filled.Pause
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material.icons.filled.Refresh
import androidx.compose.material.icons.filled.Remove
import androidx.compose.material.icons.filled.Search
import androidx.compose.material.icons.filled.Shuffle
import androidx.compose.material.icons.filled.SkipNext
import androidx.compose.material.icons.filled.SkipPrevious
import androidx.compose.material.icons.filled.Speaker
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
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
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import app.dashdeck.AppKind
import app.dashdeck.Fmt
import app.dashdeck.LocationStore
import app.dashdeck.OS
import app.dashdeck.PhotoRef
import app.dashdeck.Platform
import app.dashdeck.Settings
import app.dashdeck.Spotify
import app.dashdeck.ThemeStore
import app.dashdeck.Weather
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

/** Full-screen app with a back button. */
@Composable
fun AppScreen(kind: AppKind, onBack: () -> Unit) {
    val t = ThemeStore.current
    FullBackground {
        Column(Modifier.fillMaxSize()) {
            Row(Modifier.fillMaxWidth().padding(horizontal = 8.dp, vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
                IconButton(onClick = onBack) { Icon(Icons.AutoMirrored.Filled.ArrowBack, "Back", tint = t.ink) }
                Text(kind.title, color = t.ink, fontSize = 20.sp, fontWeight = FontWeight.Bold)
            }
            Box(Modifier.fillMaxSize()) {
                when (kind) {
                    AppKind.CLOCK -> ClockScreen()
                    AppKind.WEATHER -> WeatherScreen()
                    AppKind.MAP -> MapScreen()
                    AppKind.SPOTIFY -> SpotifyScreen()
                    AppKind.PHOTOS -> PhotosScreen()
                    AppKind.SPEED -> SpeedScreen()
                    AppKind.COMPASS -> CompassScreen()
                }
            }
        }
    }
}

@Composable
fun FullBackground(content: @Composable () -> Unit) =
    app.dashdeck.ThemeBackground(Modifier.fillMaxSize()) { content() }

@Composable
private fun Centered(content: @Composable () -> Unit) =
    Box(Modifier.fillMaxSize().padding(24.dp), contentAlignment = Alignment.Center) { content() }

// MARK: Clock

@Composable
private fun ClockScreen() {
    val now = rememberNow()
    Centered {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            AnalogClock(now, Modifier.size(280.dp))
            Spacer(Modifier.height(28.dp))
            BigValue(Fmt.time(now, seconds = true), Fmt.amPm(now), 60)
            Sub(Fmt.dayLong(now), size = 18)
            Spacer(Modifier.height(16.dp))
            TextButton(onClick = { Settings.set24h(!Settings.use24h) }) {
                Text(if (Settings.use24h) "Switch to 12-hour" else "Switch to 24-hour")
            }
        }
    }
}

// MARK: Weather

@Composable
private fun WeatherScreen() {
    val w = Weather.current
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(24.dp), horizontalAlignment = Alignment.CenterHorizontally) {
        if (w == null) {
            Sub(if (LocationStore.hasFix) "Loading weather…" else "Waiting for location…", size = 16)
        } else {
            Text(Weather.emoji(w.code), fontSize = 96.sp)
            BigValue(Fmt.temp(w.tempC), "", 88)
            Text(Weather.label(w.code), color = ThemeStore.current.ink, fontSize = 22.sp)
            Sub("H ${Fmt.temp(w.highC)}  ·  L ${Fmt.temp(w.lowC)}  ·  Wind ${if (Settings.useMph) "${Math.round(w.windKmh / 1.609)} mph" else "${Math.round(w.windKmh)} km/h"}", size = 16)
            Spacer(Modifier.height(20.dp))
            if (w.hours.isNotEmpty()) Panel { Box(Modifier.padding(16.dp)) { HourStrip(w.hours) } }
            Spacer(Modifier.height(10.dp))
            Sub("Updated ${java.time.Instant.ofEpochMilli(w.fetchedAt).atZone(java.time.ZoneId.systemDefault()).toLocalDateTime().let { Fmt.time(it) + " " + Fmt.amPm(it) }}", size = 12)
        }
        Spacer(Modifier.height(12.dp))
        TextButton(onClick = { Weather.refreshIfNeeded(force = true) }) {
            Icon(Icons.Filled.Refresh, null); Spacer(Modifier.width(6.dp)); Text("Refresh")
        }
        if (Platform.os == OS.WINDOWS) {
            Spacer(Modifier.height(12.dp))
            CityPicker()
        }
        Sub("Weather data by Open-Meteo.com", size = 11)
    }
}

/** Windows: choose a city for weather (or automatic from your internet connection). */
@Composable
fun CityPicker() {
    val scope = rememberCoroutineScope()
    var query by remember { mutableStateOf("") }
    var results by remember { mutableStateOf<List<CityResult>>(emptyList()) }
    Column(Modifier.widthIn(max = 420.dp)) {
        Sub(if (Settings.cityName.isBlank()) "Location: automatic" else "Location: ${Settings.cityName}", size = 14)
        Row(verticalAlignment = Alignment.CenterVertically) {
            OutlinedTextField(query, { query = it }, Modifier.weight(1f), placeholder = { Text("Search a city") }, singleLine = true)
            IconButton(onClick = { scope.launch { results = searchCity(query) } }) { Icon(Icons.Filled.Search, "Search", tint = ThemeStore.current.ink) }
        }
        results.forEach { c ->
            Text(c.label, color = ThemeStore.current.ink, modifier = Modifier.fillMaxWidth().clickable {
                Settings.setCity(c.label, c.lat, c.lon); results = emptyList(); query = ""
                Weather.refreshIfNeeded(force = true)
            }.padding(vertical = 8.dp))
        }
        if (Settings.cityName.isNotBlank()) TextButton(onClick = { Settings.setCity("", null, null); Platform.api.startLocation() }) {
            Text("Use automatic location")
        }
    }
}

data class CityResult(val label: String, val lat: Double, val lon: Double)

suspend fun searchCity(q: String): List<CityResult> {
    if (q.isBlank()) return emptyList()
    val text = app.dashdeck.Http.getText("https://geocoding-api.open-meteo.com/v1/search?count=6&name=" + java.net.URLEncoder.encode(q, "UTF-8")) ?: return emptyList()
    val root = runCatching { app.dashdeck.json.parseToJsonElement(text) }.getOrNull() ?: return emptyList()
    val arr = (root as? kotlinx.serialization.json.JsonObject)?.get("results") as? kotlinx.serialization.json.JsonArray ?: return emptyList()
    return arr.mapNotNull { e ->
        val o = e as? kotlinx.serialization.json.JsonObject ?: return@mapNotNull null
        fun s(k: String) = (o[k] as? kotlinx.serialization.json.JsonPrimitive)?.content
        val lat = s("latitude")?.toDoubleOrNull() ?: return@mapNotNull null
        val lon = s("longitude")?.toDoubleOrNull() ?: return@mapNotNull null
        CityResult(listOfNotNull(s("name"), s("admin1"), s("country")).joinToString(", "), lat, lon)
    }
}

// MARK: Map

@Composable
private fun MapScreen() {
    val t = ThemeStore.current
    val scope = rememberCoroutineScope()
    var center by remember { mutableStateOf<Pair<Double, Double>?>(null) }
    var zoom by remember { mutableStateOf(15) }
    var query by remember { mutableStateOf("") }
    var results by remember { mutableStateOf<List<PlaceSearch.Place>>(emptyList()) }
    var selected by remember { mutableStateOf<PlaceSearch.Place?>(null) }
    val you = LocationStore.lat?.let { la -> LocationStore.lon?.let { lo -> la to lo } }
    val c = center ?: you

    Box(Modifier.fillMaxSize()) {
        if (c == null) Centered { Sub("Waiting for location…", size = 16) }
        else OsmMap(c.first, c.second, zoom, interactive = true, modifier = Modifier.fillMaxSize(), you = you,
            markers = listOfNotNull(selected?.let { MapMarker(it.lat.toDouble(), it.lon.toDouble(), Color(0xFFFF453A)) }),
            onPan = { la, lo -> center = la to lo })

        Column(Modifier.align(Alignment.TopCenter).padding(12.dp).widthIn(max = 560.dp)) {
            Row(Modifier.clip(RoundedCornerShape(16.dp)).background(t.tile).padding(horizontal = 8.dp), verticalAlignment = Alignment.CenterVertically) {
                OutlinedTextField(query, { query = it }, Modifier.weight(1f), placeholder = { Text("Search places") }, singleLine = true)
                IconButton(onClick = { scope.launch { results = PlaceSearch.search(query, you?.first, you?.second) } }) {
                    Icon(Icons.Filled.Search, "Search", tint = t.ink)
                }
            }
            results.take(6).forEach { p ->
                Text(p.display_name, color = t.ink, maxLines = 1, overflow = TextOverflow.Ellipsis, modifier = Modifier.fillMaxWidth()
                    .background(t.tile).clickable {
                        selected = p; results = emptyList(); center = p.lat.toDouble() to p.lon.toDouble()
                    }.padding(12.dp))
            }
        }

        Column(Modifier.align(Alignment.CenterEnd).padding(12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            MapButton(Icons.Filled.Add) { zoom = (zoom + 1).coerceAtMost(19) }
            MapButton(Icons.Filled.Remove) { zoom = (zoom - 1).coerceAtLeast(3) }
            MapButton(Icons.Filled.MyLocation) { center = null; zoom = 15 }
        }

        selected?.let { p ->
            Panel(Modifier.align(Alignment.BottomCenter).padding(16.dp).widthIn(max = 560.dp).fillMaxWidth()) {
                Column(Modifier.padding(16.dp)) {
                    Text(p.display_name.substringBefore(","), color = t.ink, fontSize = 18.sp, fontWeight = FontWeight.Bold)
                    Sub(p.display_name, size = 12)
                    you?.let { (la, lo) -> Sub(Fmt.distance(LocationStore.distanceMeters(la, lo, p.lat.toDouble(), p.lon.toDouble())) + " away", size = 13) }
                    Spacer(Modifier.height(10.dp))
                    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        Button(onClick = { Platform.api.openDirections(p.lat.toDouble(), p.lon.toDouble(), p.display_name) }) {
                            Icon(Icons.Filled.Navigation, null); Spacer(Modifier.width(6.dp)); Text("Directions")
                        }
                        TextButton(onClick = { selected = null }) { Text("Close") }
                    }
                }
            }
        }
    }
}

@Composable
private fun MapButton(icon: androidx.compose.ui.graphics.vector.ImageVector, onClick: () -> Unit) {
    val t = ThemeStore.current
    Box(Modifier.size(44.dp).clip(CircleShape).background(t.tile).clickable(onClick = onClick), contentAlignment = Alignment.Center) {
        Icon(icon, null, tint = t.ink)
    }
}

// MARK: Spotify

@Composable
private fun SpotifyScreen() {
    val scope = rememberCoroutineScope()
    val t = ThemeStore.current
    if (!Spotify.connected) {
        Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(24.dp)) { SpotifySetup() }
        return
    }
    LaunchedEffect(Unit) { Spotify.start(); if (Spotify.playlists.isEmpty()) Spotify.loadLibrary() }
    var showLiked by remember { mutableStateOf(false) }
    var devicesOpen by remember { mutableStateOf(false) }
    val np = Spotify.nowPlaying

    LazyColumn(Modifier.fillMaxSize(), contentPadding = androidx.compose.foundation.layout.PaddingValues(16.dp)) {
        item {
            Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
                ArtImage(Spotify.art, 220.dp, AppKind.SPOTIFY.color)
                Spacer(Modifier.height(14.dp))
                Text(np?.title ?: "Nothing playing", color = t.ink, fontSize = 22.sp, fontWeight = FontWeight.Bold, maxLines = 1)
                Sub(np?.artist ?: "Pick a playlist below", size = 15)
                if (np != null && np.durationMs > 0) {
                    val now = rememberNow()
                    val elapsed = if (np.isPlaying) System.currentTimeMillis() - np.fetchedAt else 0
                    LinearProgressIndicator(
                        progress = { ((np.progressMs + elapsed).toFloat() / np.durationMs).coerceIn(0f, 1f) + now.second * 0f },
                        modifier = Modifier.padding(top = 12.dp).widthIn(max = 360.dp).fillMaxWidth(), color = AppKind.SPOTIFY.color
                    )
                }
                Row(Modifier.padding(top = 12.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(28.dp)) {
                    IconButton(onClick = { scope.launch { Spotify.previous() } }) { Icon(Icons.Filled.SkipPrevious, "Previous", tint = t.ink, modifier = Modifier.size(36.dp)) }
                    Box(Modifier.size(64.dp).clip(CircleShape).background(t.ink).clickable { scope.launch { Spotify.togglePlay() } }, contentAlignment = Alignment.Center) {
                        Icon(if (np?.isPlaying == true) Icons.Filled.Pause else Icons.Filled.PlayArrow, "Play/Pause", tint = t.bgBottom, modifier = Modifier.size(36.dp))
                    }
                    IconButton(onClick = { scope.launch { Spotify.next() } }) { Icon(Icons.Filled.SkipNext, "Next", tint = t.ink, modifier = Modifier.size(36.dp)) }
                }
                Box {
                    TextButton(onClick = { devicesOpen = true; scope.launch { Spotify.loadDevices() } }) {
                        Icon(Icons.Filled.Speaker, null); Spacer(Modifier.width(6.dp)); Text(np?.device?.let { "Playing on $it" } ?: "Choose device")
                    }
                    DropdownMenu(devicesOpen, { devicesOpen = false }) {
                        if (Spotify.devices.isEmpty()) DropdownMenuItem(text = { Text("No devices — open Spotify somewhere") }, onClick = { devicesOpen = false })
                        Spotify.devices.forEach { d ->
                            DropdownMenuItem(text = { Text((if (d.active) "✓ " else "") + d.name) }, onClick = { devicesOpen = false; scope.launch { Spotify.transfer(d) } })
                        }
                    }
                }
                Spotify.error?.let { Text(it, color = Color(0xFFFFD23F), fontSize = 13.sp, modifier = Modifier.padding(8.dp)) }
            }
        }
        item {
            ListRow("Shuffle Liked Songs", "${Spotify.liked.size} recent likes", null, Icons.Filled.Shuffle) { scope.launch { Spotify.shuffleLiked() } }
            ListRow(if (showLiked) "Hide Liked Songs" else "Liked Songs", "Most recent 50", null, null) { showLiked = !showLiked }
        }
        if (showLiked) items(Spotify.liked) { tr ->
            ListRow(tr.name, tr.artist, tr.imageUrl, null) { scope.launch { Spotify.playTrack(tr, Spotify.liked) } }
        }
        item { Sub("PLAYLISTS", Modifier.padding(top = 18.dp, bottom = 6.dp), size = 12) }
        items(Spotify.playlists) { p ->
            ListRow(p.name, p.count?.let { "$it songs" } ?: "Playlist", p.imageUrl, null) { scope.launch { Spotify.playPlaylist(p) } }
        }
    }
}

@Composable
private fun ListRow(title: String, subtitle: String, imageUrl: String?, icon: androidx.compose.ui.graphics.vector.ImageVector?, onClick: () -> Unit) {
    val t = ThemeStore.current
    var img by remember(imageUrl) { mutableStateOf<ImageBitmap?>(null) }
    LaunchedEffect(imageUrl) { imageUrl?.let { img = app.dashdeck.Images.load(it) } }
    Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp)).clickable(onClick = onClick).padding(8.dp), verticalAlignment = Alignment.CenterVertically) {
        Box(Modifier.size(48.dp).clip(RoundedCornerShape(8.dp)).background(t.ink.copy(alpha = 0.08f)), contentAlignment = Alignment.Center) {
            val i = img
            if (i != null) Image(i, null, Modifier.fillMaxSize(), contentScale = ContentScale.Crop)
            else if (icon != null) Icon(icon, null, tint = AppKind.SPOTIFY.color)
            else Text("♪", color = AppKind.SPOTIFY.color)
        }
        Spacer(Modifier.width(12.dp))
        Column(Modifier.weight(1f)) {
            Text(title, color = t.ink, maxLines = 1, overflow = TextOverflow.Ellipsis)
            Sub(subtitle, size = 12)
        }
        Icon(Icons.Filled.PlayArrow, null, tint = AppKind.SPOTIFY.color, modifier = Modifier.size(18.dp))
    }
}

/** Connect / disconnect + Client ID (used in the Spotify app and Settings). */
@Composable
fun SpotifySetup() {
    val t = ThemeStore.current
    val scope = rememberCoroutineScope()
    var id by remember { mutableStateOf(Spotify.clientId) }
    var busy by remember { mutableStateOf(false) }
    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        Text("Spotify", color = t.ink, fontSize = 22.sp, fontWeight = FontWeight.Bold)
        if (Spotify.connected) {
            Text("✓ Connected", color = AppKind.SPOTIFY.color, fontWeight = FontWeight.SemiBold)
            TextButton(onClick = { Spotify.disconnect() }) { Text("Disconnect", color = Color(0xFFFF453A)) }
        } else {
            Sub("Control playback, play playlists and liked songs" + if (Platform.os == OS.ANDROID) " — on your phone and in Android Auto." else ".", size = 14)
            Text("1. Go to developer.spotify.com/dashboard and create an app.", color = t.subInk, fontSize = 14.sp)
            Text("2. Add this redirect URI and tick Web API:", color = t.subInk, fontSize = 14.sp)
            Text(Platform.api.spotifyRedirectUri, color = t.ink, fontSize = 14.sp, fontWeight = FontWeight.SemiBold,
                modifier = Modifier.clip(RoundedCornerShape(8.dp)).background(t.ink.copy(alpha = 0.08f)).padding(8.dp))
            Text("3. Paste the app's Client ID here:", color = t.subInk, fontSize = 14.sp)
            OutlinedTextField(id, { id = it }, Modifier.fillMaxWidth(), placeholder = { Text("Spotify Client ID") }, singleLine = true)
            Button(
                onClick = { Spotify.clientId = id; busy = true; scope.launch { Spotify.connect(); busy = false } },
                enabled = id.isNotBlank() && !busy,
                colors = ButtonDefaults.buttonColors(containerColor = AppKind.SPOTIFY.color, contentColor = Color.Black),
                modifier = Modifier.fillMaxWidth()
            ) { Text(if (busy) "Waiting for Spotify…" else "Connect with Spotify", fontWeight = FontWeight.Bold) }
            Sub("Needs Spotify Premium. Spotify limits personal developer apps to 5 users.", size = 12)
        }
        Spotify.error?.let { Text(it, color = Color(0xFFFFD23F), fontSize = 13.sp) }
    }
}

// MARK: Photos

@Composable
private fun PhotosScreen() {
    var photos by remember { mutableStateOf<List<PhotoRef>>(emptyList()) }
    var loaded by remember { mutableStateOf(false) }
    var viewer by remember { mutableStateOf<Int?>(null) }
    LaunchedEffect(Unit) { photos = Platform.api.listPhotos(400); loaded = true }

    if (loaded && photos.isEmpty()) {
        Centered {
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                Sub(if (Platform.os == OS.ANDROID) "Allow DashDeck to see your photos." else "No photos found in your Pictures folder.", size = 16)
                if (Platform.os == OS.ANDROID) Button(onClick = { Platform.api.requestPhotoAccess() }) { Text("Allow Access") }
            }
        }
        return
    }
    LazyVerticalGrid(GridCells.Adaptive(110.dp), Modifier.fillMaxSize(), horizontalArrangement = Arrangement.spacedBy(2.dp), verticalArrangement = Arrangement.spacedBy(2.dp)) {
        items(photos.size) { i -> PhotoThumb(photos[i], Modifier.aspectRatio(1f).clickable { viewer = i }) }
    }
    viewer?.let { start -> PhotoViewer(photos, start) { viewer = null } }
}

@Composable
private fun PhotoThumb(ref: PhotoRef, modifier: Modifier) {
    var img by remember(ref) { mutableStateOf<ImageBitmap?>(null) }
    LaunchedEffect(ref) { img = Platform.api.loadPhoto(ref, 300) }
    Box(modifier.background(ThemeStore.current.ink.copy(alpha = 0.06f))) {
        img?.let { Image(it, null, Modifier.fillMaxSize(), contentScale = ContentScale.Crop) }
    }
}

@Composable
private fun PhotoViewer(photos: List<PhotoRef>, start: Int, onClose: () -> Unit) {
    var index by remember { mutableStateOf(start) }
    var playing by remember { mutableStateOf(false) }
    var img by remember { mutableStateOf<ImageBitmap?>(null) }
    LaunchedEffect(index) { img = Platform.api.loadPhoto(photos[index], 1800) }
    LaunchedEffect(playing) { while (playing) { delay(4000); index = (index + 1) % photos.size } }
    Box(Modifier.fillMaxSize().background(Color.Black).clickable { index = (index + 1) % photos.size }) {
        img?.let { Image(it, null, Modifier.fillMaxSize(), contentScale = ContentScale.Fit) }
        Row(Modifier.align(Alignment.TopEnd).padding(12.dp)) {
            TextButton(onClick = { playing = !playing }) { Text(if (playing) "Pause" else "Slideshow", color = Color.White) }
            TextButton(onClick = onClose) { Text("Close", color = Color.White) }
        }
    }
}

// MARK: Speed + Compass

@Composable
private fun SpeedScreen() {
    val max = if (Settings.useMph) 120.0 else 200.0
    val v = LocationStore.speedMps * (if (Settings.useMph) 2.23694 else 3.6)
    Centered {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            Box(Modifier.size(300.dp), contentAlignment = Alignment.Center) {
                Gauge(v, max, Modifier.fillMaxSize(), 22.dp)
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Text("${Fmt.speed(LocationStore.speedMps)}", color = ThemeStore.current.ink, fontSize = 96.sp, fontWeight = FontWeight.Bold)
                    Sub(Fmt.speedUnit, size = 18)
                }
            }
            Spacer(Modifier.height(20.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                Stat("MAX", "${Fmt.speed(LocationStore.maxSpeedMps)} ${Fmt.speedUnit}")
                Stat("TRIP", Fmt.distance(LocationStore.tripMeters))
            }
            TextButton(onClick = { LocationStore.resetTrip() }) { Text("Reset trip") }
            if (!LocationStore.hasGps) Sub("Waiting for GPS signal…", size = 14)
        }
    }
}

@Composable
private fun Stat(title: String, value: String) {
    Panel { Column(Modifier.padding(horizontal = 22.dp, vertical = 12.dp), horizontalAlignment = Alignment.CenterHorizontally) {
        Sub(title, size = 11)
        Text(value, color = ThemeStore.current.ink, fontSize = 18.sp, fontWeight = FontWeight.SemiBold)
    } }
}

@Composable
private fun CompassScreen() {
    val h = LocationStore.heading
    Centered {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            Text(h?.let { "${it.toInt()}° ${Fmt.cardinal(it)}" } ?: "—", color = ThemeStore.current.ink, fontSize = 54.sp, fontWeight = FontWeight.Bold)
            Spacer(Modifier.height(24.dp))
            CompassDial(h ?: 0.0, Modifier.size(300.dp))
        }
    }
}
