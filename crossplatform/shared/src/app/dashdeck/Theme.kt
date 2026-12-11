package app.dashdeck

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ProvideTextStyle
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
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
    // Retro / classic styling
    val radius: Int = 24,
    val chrome: Chrome = Chrome.NONE,
    val mono: Boolean = false,
    val classicFont: Boolean = false,
    val headerInkOverride: Color? = null,
    val inkOverride: Color? = null,
    val gloss: Boolean = false,
    val bevel: Boolean = false,
    val pattern: Pattern = Pattern.NONE,
    val retro: Boolean = false,
    /** Frutiger Aero glass recipe (from makeaero, MIT). */
    val aeroGlass: Boolean = false,
) {
    val ink: Color get() = inkOverride ?: if (dark) Color.White else Color(0xFF111114)
    val subInk: Color get() = inkOverride?.copy(alpha = 0.65f) ?: if (dark) Color(0x99EBEBF5) else Color(0x993C3C43)
    val headerInk: Color get() = headerInkOverride ?: ink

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

        /** Retro & classic: era-inspired window styles. */
        val classics = listOf(
            DashTheme("95", "95", false, c(0x008080), c(0x008080), Color.Transparent, Color.Transparent, c(0xC0C0C0), Color.Black, c(0x000080),
                radius = 0, chrome = Chrome.WIN95, classicFont = true, headerInkOverride = Color.White, bevel = true, retro = true),
            DashTheme("xp", "XP", false, c(0x2F6FD6), c(0x8CC5F5), Color.White.copy(.35f), Color.Transparent, c(0xECE9D8), c(0x0054E3, .7f), c(0x0054E3),
                radius = 8, chrome = Chrome.XP, classicFont = true, headerInkOverride = Color.White, pattern = Pattern.BLISS, retro = true),
            // 7.css (MIT): window #4580c4, frame #000000b3, body #f0f0f0
            DashTheme("7", "7", false, c(0x0D4A8C), c(0x041A3D), c(0x3FA7FF, .55f), c(0x67E0FF, .3f), c(0xF0F0F0), Color.Black.copy(.7f), c(0x3A7BD5),
                radius = 6, chrome = Chrome.WIN7, classicFont = true, headerInkOverride = Color.White, pattern = Pattern.AERO_STREAKS, retro = true),
            DashTheme("aqua", "Aqua", false, c(0x6EA8EA), c(0x1F4E9C), Color.White.copy(.5f), c(0xA9D8FF, .6f), c(0xF4F4F4), Color.Black.copy(.25f), c(0x2F7CF6),
                radius = 12, chrome = Chrome.AQUA, classicFont = true, headerInkOverride = Color.White, gloss = true, retro = true),
            DashTheme("platinum", "Platinum", false, c(0x9999CC), c(0x7777AA), Color.Transparent, Color.Transparent, c(0xDDDDDD), Color.Black, c(0x333399),
                radius = 2, chrome = Chrome.PLATINUM, classicFont = true, headerInkOverride = Color.White, bevel = true, pattern = Pattern.CHECKER, retro = true),
            DashTheme("frutiger", "Frutiger Aero", false, c(0x56C2FF), c(0xDFF7FF), Color.White.copy(.7f), c(0x7CE06A, .75f), Color.White.copy(.45f), Color.Black.copy(.3f), c(0x0A84FF),
                radius = 18, headerInkOverride = c(0x0B3D91), pattern = Pattern.BUBBLES, retro = true, aeroGlass = true),
            DashTheme("fluent", "Fluent", true, c(0x1B2033), c(0x0C0E16), c(0x3A6BFF, .4f), c(0xB04CFF, .28f), Color.White.copy(.07f), Color.White.copy(.12f), c(0x4CC2FF),
                radius = 8, chrome = Chrome.FLUENT, classicFont = true, pattern = Pattern.FLUENT_WAVES, retro = true),
            DashTheme("vaporwave", "Vaporwave", true, c(0x2B0B3F), c(0x12041F), c(0xFF4FD8, .45f), c(0x00F0FF, .35f), c(0x1C0E2E, .85f), c(0xFF71CE, .6f), c(0xFF71CE),
                radius = 4, headerInkOverride = c(0xFFB8F0), pattern = Pattern.SYNTH_GRID, retro = true),
            DashTheme("terminal", "Terminal", true, Color.Black, Color.Black, c(0x00FF66, .07f), Color.Transparent, c(0x030803), c(0x33FF66, .55f), c(0x33FF66),
                radius = 0, chrome = Chrome.TERMINAL, mono = true, headerInkOverride = c(0x33FF66), inkOverride = c(0x33FF66), pattern = Pattern.SCANLINES, retro = true),
        )

        val modern get() = all
        val everything get() = all + classics

        fun byId(id: String?) = everything.firstOrNull { it.id == id } ?: all.first()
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

enum class Chrome { NONE, WIN95, XP, WIN7, AQUA, PLATINUM, TERMINAL, FLUENT }
enum class Pattern { NONE, BLISS, AERO_STREAKS, BUBBLES, SCANLINES, SYNTH_GRID, CHECKER, FLUENT_WAVES }

@Composable
fun DashMaterialTheme(content: @Composable () -> Unit) {
    val t = ThemeStore.current
    val scheme = if (t.dark) darkColorScheme(primary = t.accent, background = t.bgBottom, surface = t.tile)
    else lightColorScheme(primary = t.accent, background = t.bgBottom, surface = t.tile)
    val family = when {
        t.mono -> FontFamily.Monospace
        t.classicFont -> FontFamily.SansSerif
        else -> FontFamily.Default
    }
    MaterialTheme(colorScheme = scheme) {
        ProvideTextStyle(TextStyle(fontFamily = family), content)
    }
}

/** The theme's background: gradient, two soft glows, and the theme's pattern. */
@Composable
fun ThemeBackground(modifier: Modifier = Modifier, content: @Composable BoxScope.() -> Unit = {}) {
    val t = ThemeStore.current
    Box(
        modifier
            .background(Brush.verticalGradient(listOf(t.bgTop, t.bgBottom)))
            .background(Brush.radialGradient(listOf(t.glow, Color.Transparent), center = Offset(0f, 0f), radius = 1400f))
            .background(Brush.radialGradient(listOf(t.glow2, Color.Transparent), center = Offset(2400f, 2400f), radius = 1600f))
            .drawBehind { drawPattern(t.pattern) },
        content = content
    )
}

private fun DrawScope.drawPattern(p: Pattern) {
    val w = size.width
    val h = size.height
    when (p) {
        Pattern.NONE -> Unit
        Pattern.BLISS -> {
            listOf(0.15f to 0.12f, 0.55f to 0.08f, 0.85f to 0.2f, 0.35f to 0.28f, 0.7f to 0.33f).forEach { (x, y) ->
                drawOval(Color.White.copy(alpha = 0.35f), topLeft = Offset(w * x - w * 0.17f, h * y - h * 0.03f), size = Size(w * 0.34f, h * 0.06f))
            }
            drawOval(
                Brush.verticalGradient(listOf(Color(0xFF8FD14F), Color(0xFF3E8E1F), Color(0xFF2C6E12)), startY = h * 0.67f, endY = h * 1.5f),
                topLeft = Offset(-w * 0.7f, h * 0.67f), size = Size(w * 2.2f, h * 0.9f)
            )
        }
        Pattern.AERO_STREAKS -> {
            for (i in 0 until 6) {
                rotate(-28f + i * 3f, pivot = Offset(w / 2, h / 2)) {
                    drawRect(
                        Brush.horizontalGradient(listOf(Color.Transparent, Color.White.copy(alpha = 0.13f), Color.Transparent)),
                        topLeft = Offset(-w * 0.2f, h * (0.25f + i * 0.12f)), size = Size(w * 1.4f, 30f + i * 14f)
                    )
                }
            }
        }
        Pattern.BUBBLES -> {
            listOf(Triple(0.12f, 0.2f, 60f), Triple(0.82f, 0.12f, 90f), Triple(0.7f, 0.55f, 46f), Triple(0.2f, 0.7f, 110f),
                Triple(0.5f, 0.35f, 34f), Triple(0.92f, 0.82f, 70f), Triple(0.38f, 0.9f, 52f), Triple(0.6f, 0.18f, 28f)).forEach { (x, y, r0) ->
                val r = r0 * density
                val c = Offset(x * w, y * h)
                drawCircle(Brush.radialGradient(listOf(Color.White.copy(alpha = 0.05f), Color.White.copy(alpha = 0.3f)), center = c, radius = r), r, c)
                drawCircle(Color.White.copy(alpha = 0.7f), r, c, style = Stroke(1.5f * density))
                drawOval(Color.White.copy(alpha = 0.7f), topLeft = Offset(c.x - r * 0.55f, c.y - r * 0.7f), size = Size(r * 0.6f, r * 0.35f))
            }
        }
        Pattern.SCANLINES -> {
            var y = 0f
            while (y < h) { drawRect(Color.Black.copy(alpha = 0.35f), Offset(0f, y), Size(w, 1f)); y += 3f * density }
        }
        Pattern.SYNTH_GRID -> {
            val horizon = h * 0.62f
            val sunR = minOf(w, h) * 0.22f
            drawCircle(Brush.verticalGradient(listOf(Color(0xFFFFE66D), Color(0xFFFF3CAC)), startY = horizon - sunR * 1.6f, endY = horizon + sunR * 0.4f),
                sunR, Offset(w / 2, horizon - sunR * 0.6f))
            drawRect(Color(0xFF12041F), Offset(0f, horizon), Size(w, h - horizon))
            val line = Color(0xB3FF71CE)
            for (i in 0..14) {
                val t = i / 14f
                val y = horizon + (h - horizon) * t * t
                drawLine(line, Offset(0f, y), Offset(w, y), 1.5f)
            }
            for (i in -12..12) drawLine(line, Offset(w / 2 + i * 6f, horizon), Offset(w / 2 + i * w / 10f, h), 1.5f)
        }
        Pattern.CHECKER -> {
            val s = 4f * density
            var y = 0f
            var row = 0
            while (y < h) {
                var x = if (row % 2 == 0) 0f else s
                while (x < w) { drawRect(Color.Black.copy(alpha = 0.08f), Offset(x, y), Size(s, s)); x += s * 2 }
                y += s; row++
            }
        }
        Pattern.FLUENT_WAVES -> {
            drawOval(Color(0x593A6BFF), topLeft = Offset(w * 0.05f, h * 0.35f), size = Size(w * 1.2f, h * 0.5f))
            drawOval(Color(0x47B04CFF), topLeft = Offset(-w * 0.4f, h * 0.55f), size = Size(w, h * 0.35f))
        }
    }
}

@Composable
fun FullThemeBackground(content: @Composable BoxScope.() -> Unit) =
    ThemeBackground(Modifier.fillMaxSize(), content)
