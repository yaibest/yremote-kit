plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.plugin.compose")
}

val engine = rootDir.resolve("../../build-engine/out/android")      // (tools/build-engine.sh's)

android {
    namespace = "org.example.kitviewer"
    compileSdk { version = release(37) { minorApiLevel = 1 } }
    ndkVersion = "28.2.13676358"
    defaultConfig {
        applicationId = "org.example.kitviewer"
        minSdk = 26
        targetSdk = 36
        versionCode = 1
        versionName = "1"
        ndk { abiFilters += listOf("arm64-v8a", "x86_64") }
        // -Pyremote.lib, -Pyremote.deps: libyremote and its libraries, when they are not beside yremote-kit
        val where = listOf("lib" to "YREMOTE_KIT_LIB", "deps" to "YREMOTE_KIT_DEPS").mapNotNull { (p, v) -> providers.gradleProperty("yremote.$p").orNull?.let { "-D$v=$it" } }
        externalNativeBuild { cmake { arguments += listOf("-DENGINE=${engine.absolutePath}") + where } }
    }
    externalNativeBuild { cmake { path = file("src/main/c/CMakeLists.txt") } }
    buildFeatures { compose = true }
}

kotlin { jvmToolchain(21) }

dependencies {
    implementation(project(":yremote-screen"))
    implementation(project(":yremote-files"))
    implementation(platform(kit.compose.bom))
    implementation(kit.compose.ui)
    implementation(kit.compose.material3)
    implementation(kit.activity.compose)
}
