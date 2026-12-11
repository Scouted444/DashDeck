package app.dashdeck

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color

/** A look for the whole app — same nine themes as the iPhone/Mac version. */
data class DashTheme(
    val id: String,
    val name: String,
    val dark: Boolean,
    val bgTop: Color,
    val bgBottom: Color,
    val glow: Color,
    val glow2: Color,
    val tile: Color,
    val tileStroke: Color,
    val accent: Color,
) {
    val ink: Color get() = if (dark) Color.White else Color(0xFF111114)
    val subInk: Color get() = if (dark) Color(0x99EBEBF5) else Color(0x993C3C43)

    companion object {
        private fun c(hex: Long, a: Float = 1f) = Color(hex or 0xFF000000).copy(alpha = a)

        val all = listOf(
            DashTheme("midnight", "Midnight", true, c(0x0B0C16), c(0x030305), c(0x2A3170, .75f), c(0x6B5CFF, .12f), c(0x1C1C1E), Color.White.copy(.06f), c(0x8FA2FF)),
            DashTheme("oled", "OLED Black", true, Color.Black, Color.Black, Color.Transparent, Color.Transparent, c(0x0F0F0F), Color.White.copy(.09f), c(0xFF9F0A)),
            DashTheme("aurora", "Aurora", true, c(0x05111A), c(0x02040A), c(0x13C2A3, .45f), c(0x8A4DFF, .35f), c(0x0E1A22), c(0x13C2A3, .22f), c(0x3FE0C0)),
            DashTheme("sunset", "Sunset", true, c(0x1A0B12), c(0x07040A), c(0xFF6A3D, .45f), c(0xFF2D78, .3f), c(0x22141A), c(0xFF8A4D, .2f), c(0xFF8A4D)),
            DashTheme("ocean", "Ocean", true, c(0x041526), c(0x01060D), c(0x1E6BFF, .5f), c(0x00C2FF, .22f), c(0x0B1B2B), c(0x3AA0FF, .2f), c(0x4CC3FF)),
            DashTheme("forest", "Forest", true, c(0x07140D), c(0x020604), c(0x2FBF71, .4f), c(0xC9E265, .14f), c(0x0F1D15), c(0x2FBF71, .2f), c(0x5BE08F)),
            DashTheme("neon", "Neon", true, c(0x05020A), Color.Black, c(0xFF2BD6, .4f), c(0x00E5FF, .35f), c(0x0E0A16), c(0xFF2BD6, .5f), c(0xFF4FE0)),
            DashTheme("glass", "Glass", true, c(0x3B1D8F), c(0x0B1F5C), c(0xFF4F9A, .75f), c(0x00D1FF, .6f), Color.White.copy(.12f), Color.White.copy(.22f), Color.White),
            DashTheme("daylight", "Daylight", false, c(0xF5F6FB), c(0xE7E9F2), c(0xC5CEFF, .9f), c(0xFFD9C2, .6f), Color.White, Color.Black.copy(.06f), c(0x3B5BFF)),
        )

        fun byId(id: String?) = all.firstOrNull { it.id == id } ?: all.first()
    }
}

object ThemeStore {
    var current by mutableStateOf(DashTheme.byId(Platform.api.prefs.getString("theme")))
        private set

    fun select(t: DashTheme) {
        current = t
        Platform.api.prefs.putString("theme", t.id)
    }
}

@Composable
fun DashMaterialTheme(content: @Composable () -> Unit) {
    val t = ThemeStore.current
    val scheme = if (t.dark) darkColorScheme(primary = t.accent, background = t.bgBottom, surface = t.tile)
    else lightColorScheme(primary = t.accent, background = t.bgBottom, surface = t.tile)
    MaterialTheme(colorScheme = scheme, content = content)
}

/** The theme's background: a vertical gradient with two soft glows. */
@Composable
fun ThemeBackground(modifier: Modifier = Modifier, content: @Composable BoxScope.() -> Unit = {}) {
    val t = ThemeStore.current
    Box(
        modifier
            .background(Brush.verticalGradient(listOf(t.bgTop, t.bgBottom)))
            .background(Brush.radialGradient(listOf(t.glow, Color.Transparent), center = Offset(0f, 0f), radius = 1400f))
            .background(Brush.radialGradient(listOf(t.glow2, Color.Transparent), center = Offset(2400f, 2400f), radius = 1600f)),
        content = content
    )
}

@Composable
fun FullThemeBackground(content: @Composable BoxScope.() -> Unit) =
    ThemeBackground(Modifier.fillMaxSize(), content)
