package app.dashdeck.android

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.content.ContentUris
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Looper
import android.provider.MediaStore
import android.util.Size
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.asImageBitmap
import androidx.core.content.ContextCompat
import app.dashdeck.BuildConfig
import app.dashdeck.KeyValueStore
import app.dashdeck.LocationStore
import app.dashdeck.OS
import app.dashdeck.PhotoRef
import app.dashdeck.PlatformApi
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

class AndroidPlatform(private val context: Context) : PlatformApi {
    override val os = OS.ANDROID

    /** The visible activity (for permission prompts). */
    var activity: Activity? = null

    override val dataDir: java.io.File get() = context.filesDir

    private var pickResult: CompletableDeferred<Uri?>? = null

    override suspend fun pickImage(): ByteArray? {
        val act = activity as? MainActivity ?: return null
        val result = CompletableDeferred<Uri?>()
        pickResult = result
        withContext(Dispatchers.Main) { act.imagePicker.launch("image/*") }
        val uri = result.await() ?: return null
        return withContext(Dispatchers.IO) {
            runCatching { context.contentResolver.openInputStream(uri)?.use { it.readBytes() } }.getOrNull()
        }
    }

    fun imagePicked(uri: Uri?) {
        pickResult?.complete(uri)
        pickResult = null
    }

    override val prefs: KeyValueStore = object : KeyValueStore {
        private val sp = context.getSharedPreferences("dashdeck", Context.MODE_PRIVATE)
        override fun getString(key: String): String? = sp.getString(key, null)
        override fun putString(key: String, value: String?) {
            sp.edit().apply { if (value == null) remove(key) else putString(key, value) }.apply()
        }
    }

    override val bakedSpotifyClientId: String = BuildConfig.SPOTIFY_CLIENT_ID

    override fun openUrl(url: String) {
        runCatching {
            context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        }
    }

    override fun openDirections(lat: Double, lon: Double, label: String) {
        val nav = Intent(Intent.ACTION_VIEW, Uri.parse("google.navigation:q=$lat,$lon")).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        val geo = Intent(Intent.ACTION_VIEW, Uri.parse("geo:$lat,$lon?q=$lat,$lon(${Uri.encode(label)})")).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        runCatching { context.startActivity(nav) }.onFailure { runCatching { context.startActivity(geo) } }
    }

    override fun decodeImage(bytes: ByteArray): ImageBitmap? {
        // Shrink very large pictures (like a 4K wallpaper) so they stay light on memory.
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(bytes, 0, bytes.size, bounds)
        var sample = 1
        while (maxOf(bounds.outWidth, bounds.outHeight) / (sample * 2) >= 2400) sample *= 2
        val opts = BitmapFactory.Options().apply { inSampleSize = sample }
        return BitmapFactory.decodeByteArray(bytes, 0, bytes.size, opts)?.asImageBitmap()
    }

    // MARK: Location + compass

    private var locationStarted = false
    private var headingStarted = false

    private val locationListener = object : LocationListener {
        override fun onLocationChanged(l: Location) {
            LocationStore.update(l.latitude, l.longitude, fromGps = l.provider == LocationManager.GPS_PROVIDER,
                speed = if (l.hasSpeed()) l.speed.toDouble() else 0.0, accuracy = if (l.hasAccuracy()) l.accuracy else null)
        }
        @Deprecated("Deprecated in Java")
        override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
        override fun onProviderEnabled(provider: String) {}
        override fun onProviderDisabled(provider: String) {}
    }

    fun hasLocationPermission() =
        ContextCompat.checkSelfPermission(context, Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED

    @SuppressLint("MissingPermission")
    override fun startLocation() {
        startHeading()
        if (locationStarted || !hasLocationPermission()) return
        locationStarted = true
        val lm = context.getSystemService(Context.LOCATION_SERVICE) as LocationManager
        listOf(LocationManager.GPS_PROVIDER, LocationManager.NETWORK_PROVIDER).forEach { p ->
            runCatching {
                if (lm.isProviderEnabled(p)) {
                    lm.getLastKnownLocation(p)?.let { locationListener.onLocationChanged(it) }
                    lm.requestLocationUpdates(p, 1000L, 0f, locationListener, Looper.getMainLooper())
                }
            }
        }
    }

    private fun startHeading() {
        if (headingStarted) return
        val sm = context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
        val sensor = sm.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR) ?: return
        headingStarted = true
        val rot = FloatArray(9)
        val orient = FloatArray(3)
        var smooth: Double? = null
        sm.registerListener(object : SensorEventListener {
            override fun onSensorChanged(e: SensorEvent) {
                SensorManager.getRotationMatrixFromVector(rot, e.values)
                SensorManager.getOrientation(rot, orient)
                val deg = (Math.toDegrees(orient[0].toDouble()) + 360) % 360
                val s = smooth
                // Smooth across the 359°→0° wrap.
                smooth = if (s == null) deg else {
                    var d = deg - s
                    if (d > 180) d -= 360
                    if (d < -180) d += 360
                    (s + d * 0.2 + 360) % 360
                }
                LocationStore.updateHeading(smooth!!)
            }
            override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
        }, sensor, SensorManager.SENSOR_DELAY_UI)
    }

    // MARK: Photos

    private fun photoPermission() =
        if (Build.VERSION.SDK_INT >= 33) Manifest.permission.READ_MEDIA_IMAGES else Manifest.permission.READ_EXTERNAL_STORAGE

    private fun hasPhotoPermission() =
        ContextCompat.checkSelfPermission(context, photoPermission()) == PackageManager.PERMISSION_GRANTED

    override fun requestPhotoAccess() {
        activity?.requestPermissions(arrayOf(photoPermission()), 2)
    }

    override suspend fun listPhotos(limit: Int): List<PhotoRef> = withContext(Dispatchers.IO) {
        if (!hasPhotoPermission()) return@withContext emptyList()
        val out = mutableListOf<PhotoRef>()
        runCatching {
            context.contentResolver.query(
                MediaStore.Images.Media.EXTERNAL_CONTENT_URI, arrayOf(MediaStore.Images.Media._ID),
                null, null, "${MediaStore.Images.Media.DATE_ADDED} DESC"
            )?.use { c ->
                val col = c.getColumnIndexOrThrow(MediaStore.Images.Media._ID)
                while (c.moveToNext() && out.size < limit) out.add(PhotoRef(c.getLong(col).toString()))
            }
        }
        out
    }

    override suspend fun loadPhoto(ref: PhotoRef, maxSize: Int): ImageBitmap? = withContext(Dispatchers.IO) {
        val uri = ContentUris.withAppendedId(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, ref.id.toLong())
        runCatching {
            val bmp: Bitmap? = if (Build.VERSION.SDK_INT >= 29) {
                context.contentResolver.loadThumbnail(uri, Size(maxSize, maxSize), null)
            } else {
                val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                context.contentResolver.openInputStream(uri)?.use { BitmapFactory.decodeStream(it, null, bounds) }
                var sample = 1
                while (bounds.outWidth / (sample * 2) >= maxSize && bounds.outHeight / (sample * 2) >= maxSize) sample *= 2
                context.contentResolver.openInputStream(uri)?.use {
                    BitmapFactory.decodeStream(it, null, BitmapFactory.Options().apply { inSampleSize = sample })
                }
            }
            bmp?.asImageBitmap()
        }.getOrNull()
    }

    // MARK: Spotify sign-in

    override val spotifyRedirectUri = "dashdeck://spotify-callback"
    private var pendingAuth: CompletableDeferred<String?>? = null

    override suspend fun spotifyAuthorize(authorizeUrl: String): String? {
        pendingAuth?.complete(null)
        val d = CompletableDeferred<String?>()
        pendingAuth = d
        openUrl(authorizeUrl)
        return d.await()
    }

    /** Called by MainActivity when Spotify redirects back to dashdeck://spotify-callback. */
    fun completeSpotifyAuth(url: String) {
        pendingAuth?.complete(url)
        pendingAuth = null
    }
}
