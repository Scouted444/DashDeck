package app.dashdeck.ui

import kotlinx.coroutines.launch
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.combinedClickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.ArrowForward
import androidx.compose.material.icons.filled.PictureInPicture
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.AspectRatio
import androidx.compose.material.icons.filled.Check
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.MoreVert
import androidx.compose.material3.Button
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import app.dashdeck.AppKind
import app.dashdeck.DashTile
import app.dashdeck.DashboardStore
import app.dashdeck.DashMaterialTheme
import app.dashdeck.DashTheme
import app.dashdeck.Fmt
import app.dashdeck.LocationStore
import app.dashdeck.OS
import app.dashdeck.Platform
import app.dashdeck.Settings
import app.dashdeck.Spotify
import app.dashdeck.ThemeBackground
import app.dashdeck.ThemeStore
import app.dashdeck.TileSize
import app.dashdeck.Weather

/** Navigation state shared with the platform shells (back button, widget taps…). */
object Nav {
    var opened by mutableStateOf<AppKind?>(null)
    var showLibrary by mutableStateOf(false)
    var showSettings by mutableStateOf(false)
    var editing by mutableStateOf(false)

    /** Returns true if something was closed (for the Android back button). */
    fun back(): Boolean = when {
        opened != null -> { opened = null; true }
        showSettings -> { showSettings = false; true }
        showLibrary -> { showLibrary = false; true }
        editing -> { editing = false; true }
        else -> false
    }
}

/** The whole app. */
@Composable
fun DashApp() {
    DashMaterialTheme {
        LaunchedEffect(Unit) {
            Platform.api.startLocation()
            Spotify.start()
            Weather.refreshIfNeeded()
        }
        Box(Modifier.fillMaxSize()) {
            HomeScreen()
            Nav.opened?.let { AppScreen(it) { Nav.opened = null } }
            if (Nav.showLibrary) Overlay("Apps", { Nav.showLibrary = false }) { LibraryContent() }
            if (Nav.showSettings) Overlay("Settings", { Nav.showSettings = false }) { SettingsContent() }
        }
    }
}

@Composable
private fun HomeScreen() {
    val t = ThemeStore.current
    ThemeBackground(Modifier.fillMaxSize()) {
        BoxWithConstraints(Modifier.fillMaxSize()) {
            val cols = when {
                maxWidth > 1300.dp -> 6
                maxWidth > 700.dp -> 4
                else -> 2
            }
            Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(horizontal = 16.dp)) {
                Header()
                Spacer(Modifier.height(16.dp))
                val tiles = DashboardStore.visibleTiles
                if (tiles.isEmpty()) {
                    Column(Modifier.fillMaxWidth().padding(top = 60.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                        Text("No apps yet", color = t.ink, fontSize = 20.sp, fontWeight = FontWeight.Bold)
                        Sub("Add Clock, Maps, Spotify and more.")
                        Spacer(Modifier.height(12.dp))
                        Button(onClick = { Nav.showLibrary = true }) { Text("Add Apps") }
                    }
                } else {
                    DashGrid(tiles, cols, Modifier.fillMaxWidth()) { tile -> HomeTile(tile) }
                }
                Spacer(Modifier.height(if (Nav.editing) 120.dp else 30.dp))
            }
            if (Nav.editing) EditBar(Modifier.align(Alignment.BottomCenter))
        }
    }
}

@Composable
private fun Header() {
    val t = ThemeStore.current
    val now = rememberNow(30_000)
    var menu by remember { mutableStateOf(false) }
    Row(Modifier.fillMaxWidth().padding(top = 16.dp), verticalAlignment = Alignment.Bottom) {
        Column(Modifier.weight(1f)) {
            Text(Fmt.dayLong(now).uppercase(), color = t.headerInk.copy(alpha = 0.75f), fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
            Text(greeting(now.hour), color = t.headerInk, fontSize = 30.sp, fontWeight = FontWeight.Bold)
        }
        Weather.current?.let { w ->
            Row(Modifier.clip(CircleShape).background(t.headerInk.copy(alpha = 0.14f)).padding(horizontal = 12.dp, vertical = 6.dp),
                verticalAlignment = Alignment.CenterVertically) {
                Text(Weather.emoji(w.code), fontSize = 16.sp)
                Spacer(Modifier.width(6.dp))
                Text(Fmt.temp(w.tempC), color = t.headerInk, fontWeight = FontWeight.SemiBold, fontSize = 16.sp)
            }
        }
        if (!Nav.editing) {
            IconButton(onClick = { Nav.showLibrary = true }) { Icon(Icons.Filled.Add, "Add app", tint = t.accent) }
            Box {
                IconButton(onClick = { menu = true }) { Icon(Icons.Filled.MoreVert, "Menu", tint = t.accent) }
                DropdownMenu(menu, { menu = false }) {
                    DropdownMenuItem(text = { Text("Edit Home Screen") }, onClick = { menu = false; Nav.editing = true })
                    if (Platform.api.supportsDeskTiles) {
                        DashboardStore.visibleTiles.forEach { tile ->
                            DropdownMenuItem(text = { Text("Pop out ${tile.kind.title} to desktop") }, onClick = { menu = false; Platform.api.popOut(tile.kind) })
                        }
                    }
                    DropdownMenuItem(text = { Text("Settings") }, onClick = { menu = false; Nav.showSettings = true })
                }
            }
        }
    }
}

private fun greeting(hour: Int) = when (hour) {
    in 5..11 -> "Good morning"
    in 12..16 -> "Good afternoon"
    in 17..21 -> "Good evening"
    else -> "Late drive?"
}

@OptIn(ExperimentalFoundationApi::class)
@Composable
private fun HomeTile(tile: DashTile) {
    var menu by remember { mutableStateOf(false) }
    Box(Modifier.fillMaxSize()) {
        TileCard(tile, Modifier
            .rotate(if (Nav.editing) wiggle(tile) else 0f)
            .combinedClickable(
                onClick = { if (!Nav.editing) Nav.opened = tile.kind },
                onLongClick = { if (!Nav.editing) menu = true }
            ))
        if (Nav.editing) EditControls(tile, Modifier.align(Alignment.TopEnd))
        DropdownMenu(menu, { menu = false }) {
            TileSize.entries.forEach { s ->
                DropdownMenuItem(text = { Text((if (tile.size == s) "✓ " else "") + s.label) }, onClick = { menu = false; DashboardStore.setSize(tile.kind, s) })
            }
            HorizontalDivider()
            if (Platform.api.supportsDeskTiles) DropdownMenuItem(text = { Text("Pop Out to Desktop") }, onClick = { menu = false; Platform.api.popOut(tile.kind) })
            DropdownMenuItem(text = { Text("Edit Home Screen") }, onClick = { menu = false; Nav.editing = true })
            DropdownMenuItem(text = { Text("Remove", color = Color(0xFFFF453A)) }, onClick = { menu = false; DashboardStore.remove(tile.kind) })
        }
    }
}

private fun wiggle(tile: DashTile): Float = if (tile.kind.ordinal % 2 == 0) 0.8f else -0.8f

/** Move / resize / remove buttons shown on each tile while editing. */
@Composable
private fun EditControls(tile: DashTile, modifier: Modifier) {
    Row(modifier.padding(6.dp), horizontalArrangement = Arrangement.spacedBy(4.dp)) {
        SmallRound(Icons.AutoMirrored.Filled.ArrowBack) { DashboardStore.move(tile.kind, -1) }
        SmallRound(Icons.AutoMirrored.Filled.ArrowForward) { DashboardStore.move(tile.kind, 1) }
        SmallRound(Icons.Filled.AspectRatio) {
            val next = TileSize.entries[(tile.size.ordinal + 1) % TileSize.entries.size]
            DashboardStore.setSize(tile.kind, next)
        }
        if (Platform.api.supportsDeskTiles) SmallRound(Icons.Filled.PictureInPicture) { Platform.api.popOut(tile.kind) }
        SmallRound(Icons.Filled.Close, Color(0xFFFF453A)) { DashboardStore.remove(tile.kind) }
    }
}

@Composable
private fun SmallRound(icon: androidx.compose.ui.graphics.vector.ImageVector, bg: Color = Color(0xCC3A3A40), onClick: () -> Unit) {
    Box(Modifier.size(30.dp).clip(CircleShape).background(bg).clickable(onClick = onClick), contentAlignment = Alignment.Center) {
        Icon(icon, null, tint = Color.White, modifier = Modifier.size(16.dp))
    }
}

@Composable
private fun EditBar(modifier: Modifier) {
    val t = ThemeStore.current
    Row(
        modifier.padding(16.dp).widthIn(max = 560.dp).fillMaxWidth().clip(RoundedCornerShape(22.dp))
            .background(t.tile).border(1.dp, t.tileStroke, RoundedCornerShape(22.dp)).padding(12.dp),
        horizontalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        OutlinedButton(onClick = { Nav.showLibrary = true }, Modifier.weight(1f)) { Icon(Icons.Filled.Add, null); Spacer(Modifier.width(6.dp)); Text("Add App") }
        Button(onClick = { Nav.editing = false }, Modifier.weight(1f)) { Text("Done", fontWeight = FontWeight.Bold) }
    }
}

/** Full-screen panel with a title and close button. */
@Composable
fun Overlay(title: String, onClose: () -> Unit, content: @Composable () -> Unit) {
    val t = ThemeStore.current
    ThemeBackground(Modifier.fillMaxSize()) {
        Column(Modifier.fillMaxSize()) {
            Row(Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 10.dp), verticalAlignment = Alignment.CenterVertically) {
                Text(title, color = t.ink, fontSize = 24.sp, fontWeight = FontWeight.Bold, modifier = Modifier.weight(1f))
                TextButton(onClick = onClose) { Text("Done", fontWeight = FontWeight.Bold) }
            }
            Box(Modifier.fillMaxSize()) { content() }
        }
    }
}

// MARK: - App library

@Composable
private fun LibraryContent() {
    val t = ThemeStore.current
    var picked by remember { mutableStateOf<AppKind?>(null) }
    var size by remember { mutableStateOf(TileSize.SMALL) }
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(16.dp)) {
        picked?.let { kind ->
            Panel(Modifier.fillMaxWidth()) {
                Column(Modifier.padding(16.dp)) {
                    Text(kind.title, color = t.ink, fontSize = 20.sp, fontWeight = FontWeight.Bold)
                    Sub(kind.blurb, size = 14)
                    Spacer(Modifier.height(12.dp))
                    BoxWithConstraints(Modifier.fillMaxWidth()) {
                        val cell = (minOf(maxWidth, 380.dp) - 12.dp) / 2
                        val w = if (size == TileSize.SMALL) cell else cell * 2 + 12.dp
                        val h = if (size == TileSize.LARGE) cell * 0.92f * 2 + 12.dp else cell * 0.92f
                        Box(Modifier.size(w, h).align(Alignment.Center)) { TileCard(DashTile(kind, size)) }
                    }
                    Spacer(Modifier.height(12.dp))
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        TileSize.entries.forEach { s ->
                            if (s == size) Button(onClick = { size = s }) { Text(s.label) }
                            else OutlinedButton(onClick = { size = s }) { Text(s.label) }
                        }
                    }
                    Spacer(Modifier.height(8.dp))
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        if (DashboardStore.isInstalled(kind)) {
                            Button(onClick = { DashboardStore.setSize(kind, size); picked = null }) { Text("Update Size") }
                            TextButton(onClick = { DashboardStore.remove(kind); picked = null }) { Text("Remove", color = Color(0xFFFF453A)) }
                        } else {
                            Button(onClick = { DashboardStore.add(kind, size); picked = null }) { Text("Add to Dashboard") }
                        }
                        TextButton(onClick = { picked = null }) { Text("Cancel") }
                    }
                }
            }
            Spacer(Modifier.height(16.dp))
        }
        AppKind.available.chunked(2).forEach { row ->
            Row(horizontalArrangement = Arrangement.spacedBy(12.dp), modifier = Modifier.padding(bottom = 12.dp)) {
                row.forEach { kind ->
                    val installed = DashboardStore.isInstalled(kind)
                    Panel(Modifier.weight(1f).clickable { picked = kind; size = DashboardStore.sizeOf(kind) ?: kind.defaultSize }) {
                        Column(Modifier.padding(14.dp)) {
                            Row(verticalAlignment = Alignment.CenterVertically) {
                                Box(Modifier.size(44.dp).clip(RoundedCornerShape(12.dp))
                                    .background(Brush.linearGradient(listOf(kind.color, kind.color.copy(alpha = 0.6f)))),
                                    contentAlignment = Alignment.Center) { Icon(kind.icon, null, tint = Color.White) }
                                Spacer(Modifier.weight(1f))
                                if (installed) Icon(Icons.Filled.Check, "Added", tint = Color(0xFF30D158))
                                else Icon(Icons.Filled.Add, "Add", tint = t.subInk)
                            }
                            Spacer(Modifier.height(8.dp))
                            Text(kind.title, color = t.ink, fontWeight = FontWeight.SemiBold)
                            Sub(kind.blurb, size = 12)
                        }
                    }
                }
                if (row.size == 1) Spacer(Modifier.weight(1f))
            }
        }
    }
}

// MARK: - Settings

@Composable
private fun SettingsContent() {
    val t = ThemeStore.current
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(16.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Section("Theme") {
            DashTheme.all.chunked(3).forEach { row ->
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.padding(bottom = 10.dp)) {
                    row.forEach { theme -> ThemeSwatch(theme, Modifier.weight(1f)) }
                }
            }
        }
        Section("Retro & Classic themes") {
            DashTheme.classics.chunked(3).forEach { row ->
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.padding(bottom = 10.dp)) {
                    row.forEach { theme -> ThemeSwatch(theme, Modifier.weight(1f)) }
                }
            }
        }
        Section("Wallpaper") {
            val scope = rememberCoroutineScope()
            var status by remember { mutableStateOf<String?>(null) }
            Text("Download any wallpaper from frutigeraeroarchive.org, then choose it here. It shows behind every theme until you remove it.",
                color = t.subInk, fontSize = 13.sp)
            Spacer(Modifier.height(8.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                OutlinedButton(onClick = { Platform.api.openUrl(app.dashdeck.CustomWallpaper.ARCHIVE_URL) }) { Text("Browse archive") }
                OutlinedButton(onClick = {
                    scope.launch {
                        val bytes = Platform.api.pickImage() ?: return@launch
                        status = if (app.dashdeck.CustomWallpaper.set(bytes)) null else "Couldn't open that image."
                    }
                }) { Text("Choose image…") }
                if (app.dashdeck.CustomWallpaper.image != null)
                    OutlinedButton(onClick = { app.dashdeck.CustomWallpaper.clear() }) { Text("Remove") }
            }
            status?.let { Text(it, color = t.subInk, fontSize = 12.sp) }
        }
        Section("Units") {
            ToggleRow("Speed in mph (off = km/h)", Settings.useMph) { Settings.setMph(it) }
            ToggleRow("Temperature in °F (off = °C)", Settings.useFahrenheit) { Settings.setFahrenheit(it) }
            ToggleRow("24-hour clock", Settings.use24h) { Settings.set24h(it) }
        }
        Section("Spotify") { SpotifySetup() }
        if (Platform.os == OS.WINDOWS) Section("Weather location") { CityPicker() }
        if (Platform.os == OS.ANDROID) Section("Android Auto") {
            Text("DashDeck shows up in Android Auto as a media app: a Dash folder (time, speed, weather) and your Spotify playlists and liked songs, with the car's play/pause and skip buttons controlling Spotify.", color = t.subInk, fontSize = 14.sp)
            Spacer(Modifier.height(6.dp))
            Text("Because DashDeck isn't from the Play Store, turn on Android Auto → Developer settings → Unknown sources once.", color = t.subInk, fontSize = 14.sp)
        }
        Section("Credits & Licenses") {
            Text("The Retro & Classic themes are built on these open-source remakes (MIT License). DashDeck isn't affiliated with or endorsed by Microsoft or Apple.",
                color = t.subInk, fontSize = 13.sp)
            Spacer(Modifier.height(8.dp))
            app.dashdeck.Credits.items.forEach { c ->
                Column(Modifier.fillMaxWidth().clickable { Platform.api.openUrl(c.url) }.padding(vertical = 6.dp)) {
                    Text(c.name, color = t.ink, fontWeight = FontWeight.SemiBold)
                    Text(c.usedFor, color = t.subInk, fontSize = 13.sp)
                    Text(c.copyright + " · MIT License · " + c.url, color = t.subInk, fontSize = 11.sp)
                }
            }
            var showLicense by remember { mutableStateOf(false) }
            TextButton(onClick = { showLicense = !showLicense }) { Text(if (showLicense) "Hide license text" else "Show MIT License text") }
            if (showLicense) Text(app.dashdeck.Credits.mitText, color = t.subInk, fontSize = 11.sp)
        }
        Section("Reset") {
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                OutlinedButton(onClick = { DashboardStore.reset() }) { Text("Reset layout") }
                if (Platform.os == OS.ANDROID) OutlinedButton(onClick = { LocationStore.resetTrip() }) { Text("Reset trip") }
            }
        }
    }
}

@Composable
private fun Section(title: String, content: @Composable () -> Unit) {
    Panel(Modifier.fillMaxWidth()) {
        Column(Modifier.padding(16.dp)) {
            Text(title.uppercase(), color = ThemeStore.current.subInk, fontSize = 12.sp, fontWeight = FontWeight.Bold)
            Spacer(Modifier.height(10.dp))
            content()
        }
    }
}

@Composable
private fun ToggleRow(label: String, value: Boolean, onChange: (Boolean) -> Unit) {
    Row(Modifier.fillMaxWidth().padding(vertical = 4.dp), verticalAlignment = Alignment.CenterVertically) {
        Text(label, color = ThemeStore.current.ink, modifier = Modifier.weight(1f))
        Switch(value, onChange)
    }
}

@Composable
private fun ThemeSwatch(theme: DashTheme, modifier: Modifier) {
    val selected = ThemeStore.current.id == theme.id
    Column(modifier.clickable { ThemeStore.select(theme) }, horizontalAlignment = Alignment.CenterHorizontally) {
        Box(
            Modifier.fillMaxWidth().height(86.dp).clip(RoundedCornerShape(16.dp))
                .background(Brush.verticalGradient(listOf(theme.bgTop, theme.bgBottom)))
                .background(Brush.radialGradient(listOf(theme.glow, Color.Transparent)))
                .border(if (selected) 3.dp else 1.dp, if (selected) theme.accent else Color.Gray.copy(alpha = 0.3f), RoundedCornerShape(16.dp))
                .padding(8.dp)
        ) {
            val r = RoundedCornerShape(minOf(theme.radius / 3, 6).dp)
            val bar = when (theme.chrome) {
                app.dashdeck.Chrome.NONE -> null
                app.dashdeck.Chrome.WIN95 -> Brush.horizontalGradient(listOf(Color(0xFF000080), Color(0xFF1084D0)))
                app.dashdeck.Chrome.XP -> Brush.verticalGradient(listOf(Color(0xFF3D95FF), Color(0xFF0846C4)))
                app.dashdeck.Chrome.AQUA -> Brush.verticalGradient(listOf(Color(0xFFF2F2F2), Color(0xFFC9C9C9)))
                app.dashdeck.Chrome.PLATINUM -> Brush.verticalGradient(listOf(Color(0xFFBBBBBB), Color(0xFFBBBBBB)))
                else -> Brush.verticalGradient(listOf(theme.accent.copy(alpha = 0.4f), theme.accent.copy(alpha = 0.4f)))
            }
            @Composable
            fun Mini(m: Modifier, fill: Color) = Column(m.height(26.dp).clip(r).background(fill).border(1.dp, theme.tileStroke, r)) {
                if (bar != null) Box(Modifier.fillMaxWidth().height(5.dp).background(bar))
            }
            Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                Mini(Modifier.fillMaxWidth(), theme.tile)
                Row(horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                    Mini(Modifier.weight(1f), theme.tile)
                    Mini(Modifier.weight(1f), theme.accent.copy(alpha = 0.8f))
                }
            }
        }
        Spacer(Modifier.height(4.dp))
        Text(theme.name, color = ThemeStore.current.ink, fontSize = 12.sp, fontWeight = if (selected) FontWeight.Bold else FontWeight.Normal)
    }
}
