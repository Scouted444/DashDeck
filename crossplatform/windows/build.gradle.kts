import org.jetbrains.compose.desktop.application.dsl.TargetFormat
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    kotlin("jvm")
    kotlin("plugin.compose")
    kotlin("plugin.serialization")
    id("org.jetbrains.compose")
}

val buildNumber = System.getenv("BUILD_NUMBER") ?: "1"

kotlin {
    compilerOptions { jvmTarget.set(JvmTarget.JVM_17) }
}
java {
    sourceCompatibility = JavaVersion.VERSION_17
    targetCompatibility = JavaVersion.VERSION_17
}

sourceSets["main"].kotlin.srcDirs("src/main/kotlin", "../shared/src")

dependencies {
    implementation(compose.desktop.currentOs)
    implementation(compose.material3)
    implementation(compose.materialIconsExtended)
    implementation("com.squareup.okhttp3:okhttp:4.12.0")
    implementation("org.jetbrains.kotlinx:kotlinx-serialization-json:1.7.3")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-swing:1.9.0")
}

// Baked-in Spotify Client ID (optional) — written to a resource at build time.
val writeConfig by tasks.registering {
    val out = layout.buildDirectory.dir("generated/config")
    outputs.dir(out)
    doLast {
        val f = out.get().file("dashdeck-config.properties").asFile
        f.parentFile.mkdirs()
        f.writeText("spotifyClientId=${System.getenv("SPOTIFY_CLIENT_ID") ?: ""}\n")
    }
}
sourceSets["main"].resources.srcDir(writeConfig)
sourceSets["main"].resources.srcDir("../shared/resources")

compose.desktop {
    application {
        mainClass = "app.dashdeck.windows.MainKt"
        nativeDistributions {
            targetFormats(TargetFormat.Msi, TargetFormat.Exe)
            packageName = "DashDeck"
            packageVersion = "1.0.$buildNumber"
            description = "Your car's dashboard, on Windows"
            vendor = "Scouted444"
            modules("java.net.http", "jdk.httpserver", "java.prefs")
            windows {
                menu = true
                shortcut = true
                dirChooser = true
                perUserInstall = true
                upgradeUuid = "6f1d1c52-8a8e-4f0e-9a4c-4d2e7c9b1a11"
                iconFile.set(project.file("icon.ico"))
            }
        }
    }
}
