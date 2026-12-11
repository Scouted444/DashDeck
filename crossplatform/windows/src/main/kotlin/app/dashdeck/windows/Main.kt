package app.dashdeck.windows

import androidx.compose.foundation.ContextMenuArea
import androidx.compose.foundation.ContextMenuItem
import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.combinedClickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.window.WindowDraggableArea
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.snapshotFlow
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.graphics.painter.BitmapPainter
import androidx.compose.ui.graphics.painter.Painter
import androidx.compose.ui.graphics.toComposeImageBitmap
import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.ApplicationScope
import androidx.compose.ui.window.Tray
import androidx.compose.ui.window.Window
import androidx.compose.ui.window.WindowPosition
import androidx.compose.ui.window.application
import androidx.compose.ui.window.rememberWindowState
import app.dashdeck.AppKind
import app.dashdeck.DashMaterialTheme
import app.dashdeck.DashTile
import app.dashdeck.DashboardStore
import app.dashdeck.Platform
import app.dashdeck.TileSize
import app.dashdeck.json
import app.dashdeck.ui.DashApp
import app.dashdeck.ui.Nav
import app.dashdeck.ui.TileCard
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.builtins.MapSerializer
import kotlinx.serialization.builtins.serializer
import org.jetbrains.skia.Image

fun main() {
    Platform.api = WindowsPlatform()
    DeskTiles.restore()

    application {
        var mainVisible by remember { mutableStateOf(true) }
        val icon = remember { appIcon() }

        // Tray icon: lets desk tiles stay on the desktop after the main window is closed.
        Tray(
            icon = icon,
            tooltip = "DashDeck",
            onAction = { mainVisible = true },
            menu = {
                Item("Show DashDeck", onClick = { mainVisible = true })
                Menu("Pop Out to Desktop") {
                    AppKind.available.forEach { k -> Item(k.title, onClick = { DeskTiles.open(k) }) }
                }
                Separator()
                Item("Quit DashDeck", onClick = ::exitApplication)
            }
        )

        if (mainVisible) {
            Window(
                onCloseRequest = { if (DeskTiles.openKinds.isEmpty()) exitApplication() else mainVisible = false },
                title = "DashDeck",
                icon = icon,
                state = rememberWindowState(size = DpSize(1180.dp, 820.dp))
            ) {
                LaunchedEffect(Unit) { window.minimumSize = java.awt.Dimension(640, 520) }
                DashApp()
            }
        }

        DeskTiles.openKinds.toList().forEach { kind ->
            key(kind) {
                DeskTileWindow(kind, icon) { mainVisible = true; Nav.opened = kind }
            }
        }
    }
}

private fun appIcon(): Painter {
    val bytes = WindowsPlatform::class.java.classLoader.getResourceAsStream("dashdeck-icon.png")?.use { it.readBytes() }
    return BitmapPainter(Image.makeFromEncoded(bytes ?: ByteArray(0)).toComposeImageBitmap())
}

// MARK: - Desk tiles

@Serializable
data class DeskTileSettings(
    val opacity: Float = 1f,
    val onTop: Boolean = false,
    val size: TileSize? = null,
    val x: Float? = null,
    val y: Float? = null,
)

/** Tiles popped out onto the Windows desktop. Remembered across launches. */
object DeskTiles {
    val openKinds = mutableStateListOf<AppKind>()
    private val settings = mutableStateMapOfSafe()

    private fun mutableStateMapOfSafe() = androidx.compose.runtime.mutableStateMapOf<AppKind, DeskTileSettings>()

    fun restore() {
        val prefs = Platform.api.prefs
        prefs.getString("desk.settings")?.let { raw ->
            runCatching { json.decodeFromString(MapSerializer(String.serializer(), DeskTileSettings.serializer()), raw) }
                .getOrNull()?.forEach { (k, v) -> runCatching { AppKind.valueOf(k) }.getOrNull()?.let { settings[it] = v } }
        }
        prefs.getString("desk.open")?.let { raw ->
            runCatching { json.decodeFromString(ListSerializer(String.serializer()), raw) }.getOrNull()
                ?.mapNotNull { runCatching { AppKind.valueOf(it) }.getOrNull() }
                ?.filter { it.isAvailable }
                ?.forEach { if (it !in openKinds) openKinds.add(it) }
        }
    }

    fun settings(k: AppKind) = settings[k] ?: DeskTileSettings()
    fun sizeOf(k: AppKind) = settings(k).size ?: DashboardStore.sizeOf(k) ?: k.defaultSize

    fun open(k: AppKind) { if (k !in openKinds) { openKinds.add(k); save() } }
    fun close(k: AppKind) { openKinds.remove(k); save() }

    fun update(k: AppKind, change: (DeskTileSettings) -> DeskTileSettings) {
        settings[k] = change(settings(k)); save()
    }

    private fun save() {
        val prefs = Platform.api.prefs
        prefs.putString("desk.open", json.encodeToString(ListSerializer(String.serializer()), openKinds.map { it.name }))
        prefs.putString("desk.settings", json.encodeToString(
            MapSerializer(String.serializer(), DeskTileSettings.serializer()), settings.mapKeys { it.key.name }))
    }

    fun windowSize(s: TileSize): DpSize {
        val cell = 220.dp; val gap = 12.dp; val pad = 12.dp
        return when (s) {
            TileSize.SMALL -> DpSize(cell + pad, cell * 0.92f + pad)
            TileSize.WIDE -> DpSize(cell * 2 + gap + pad, cell * 0.92f + pad)
            TileSize.LARGE -> DpSize(cell * 2 + gap + pad, cell * 0.92f * 2 + gap + pad)
        }
    }
}

/** One tile in its own borderless, see-through window. Drag it anywhere; right-click for options. */
@OptIn(ExperimentalFoundationApi::class)
@Composable
private fun ApplicationScope.DeskTileWindow(kind: AppKind, icon: Painter, onOpenMain: () -> Unit) {
    val s = DeskTiles.settings(kind)
    val size = DeskTiles.sizeOf(kind)
    val state = rememberWindowState(
        position = if (s.x != null && s.y != null) WindowPosition(s.x.dp, s.y.dp) else WindowPosition.Aligned(Alignment.TopEnd),
        size = DeskTiles.windowSize(size)
    )
    LaunchedEffect(size) { state.size = DeskTiles.windowSize(size) }

    Window(
        onCloseRequest = { DeskTiles.close(kind) },
        state = state,
        title = kind.title,
        icon = icon,
        undecorated = true,
        transparent = true,
        resizable = false,
        alwaysOnTop = s.onTop,
    ) {
        // Remember where the tile was dropped.
        LaunchedEffect(Unit) {
            snapshotFlow { state.position }.collect { p ->
                if (p is WindowPosition.Absolute) DeskTiles.update(kind) { it.copy(x = p.x.value, y = p.y.value) }
            }
        }
        DashMaterialTheme {
            ContextMenuArea(items = {
                listOf(1f, 0.9f, 0.75f, 0.6f, 0.45f, 0.3f).map { o ->
                    ContextMenuItem((if (s.opacity == o) "✓ " else "    ") + if (o == 1f) "Solid (100%)" else "${(o * 100).toInt()}% opacity") {
                        DeskTiles.update(kind) { it.copy(opacity = o) }
                    }
                } + listOf(
                    ContextMenuItem((if (s.onTop) "✓ " else "    ") + "Always on top") { DeskTiles.update(kind) { it.copy(onTop = !it.onTop) } },
                ) + TileSize.entries.map { sz ->
                    ContextMenuItem((if (size == sz) "✓ " else "    ") + "Size: ${sz.label}") { DeskTiles.update(kind) { it.copy(size = sz) } }
                } + listOf(
                    ContextMenuItem("Open ${kind.title} in DashDeck", onOpenMain),
                    ContextMenuItem("Remove from desktop") { DeskTiles.close(kind) },
                )
            }) {
                WindowDraggableArea {
                    Box(
                        Modifier.fillMaxSize().padding(6.dp).alpha(s.opacity)
                            .combinedClickable(onClick = {}, onDoubleClick = onOpenMain),
                        contentAlignment = Alignment.Center
                    ) {
                        TileCard(DashTile(kind, size))
                    }
                }
            }
        }
    }
}
