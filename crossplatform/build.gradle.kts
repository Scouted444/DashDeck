// DashDeck for Android (+ Android Auto) and Windows.
// Both apps compile the shared Kotlin/Compose code in ../shared/src.
plugins {
    id("com.android.application") version "8.13.0" apply false
    kotlin("android") version "2.2.20" apply false
    kotlin("jvm") version "2.2.20" apply false
    kotlin("plugin.compose") version "2.2.20" apply false
    kotlin("plugin.serialization") version "2.2.20" apply false
    id("org.jetbrains.compose") version "1.9.3" apply false
}
