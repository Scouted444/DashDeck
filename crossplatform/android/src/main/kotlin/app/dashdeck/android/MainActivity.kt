package app.dashdeck.android

import android.Manifest
import android.app.Application
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import androidx.activity.ComponentActivity
import androidx.activity.compose.BackHandler
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.ui.Modifier
import app.dashdeck.Platform
import app.dashdeck.ThemeBackground
import app.dashdeck.ui.DashApp
import app.dashdeck.ui.Nav

class DashApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        ensurePlatform(this)
    }

    companion object {
        fun ensurePlatform(app: android.content.Context): AndroidPlatform {
            if (!Platform.isReady) Platform.api = AndroidPlatform(app.applicationContext)
            return Platform.api as AndroidPlatform
        }
    }
}

class MainActivity : ComponentActivity() {
    private val platform get() = Platform.api as AndroidPlatform

    /** Picks a wallpaper image from Photos, Downloads or any file app. */
    val imagePicker = registerForActivityResult(ActivityResultContracts.GetContent()) { uri -> platform.imagePicked(uri) }

    override fun onCreate(savedInstanceState: Bundle?) {
        enableEdgeToEdge()
        super.onCreate(savedInstanceState)
        DashApplication.ensurePlatform(application)
        platform.activity = this
        // A dashboard on a dash mount shouldn't fall asleep.
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)

        askPermissions()
        handleIntent(intent)

        setContent {
            BackHandler(enabled = Nav.opened != null || Nav.showSettings || Nav.showLibrary || Nav.editing) { Nav.back() }
            ThemeBackground(Modifier.fillMaxSize()) {
                Box(Modifier.fillMaxSize().safeDrawingPadding()) { DashApp() }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleIntent(intent)
    }

    override fun onResume() {
        super.onResume()
        platform.activity = this
    }

    override fun onDestroy() {
        if (platform.activity === this) platform.activity = null
        super.onDestroy()
    }

    private fun handleIntent(intent: Intent?) {
        val data = intent?.data ?: return
        if (data.scheme == "dashdeck" && data.host == "spotify-callback") platform.completeSpotifyAuth(data.toString())
    }

    private fun askPermissions() {
        val wanted = buildList {
            add(Manifest.permission.ACCESS_FINE_LOCATION)
            add(Manifest.permission.ACCESS_COARSE_LOCATION)
            add(if (Build.VERSION.SDK_INT >= 33) Manifest.permission.READ_MEDIA_IMAGES else Manifest.permission.READ_EXTERNAL_STORAGE)
            if (Build.VERSION.SDK_INT >= 33) add(Manifest.permission.POST_NOTIFICATIONS)
        }.filter { checkSelfPermission(it) != PackageManager.PERMISSION_GRANTED }
        if (wanted.isNotEmpty()) requestPermissions(wanted.toTypedArray(), 1)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        Platform.api.startLocation()
    }
}
