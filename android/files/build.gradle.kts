// The computer's files, and what is being moved, for a session of the screen module's.
plugins {
    id("com.android.library")
    id("org.jetbrains.kotlin.plugin.compose")
}

android {
    namespace = "best.yai.yremote.files"
    compileSdk { version = release(37) { minorApiLevel = 1 } }
    defaultConfig { minSdk = 26 }
    buildFeatures { compose = true }
}

kotlin { jvmToolchain(21) }

dependencies {
    api(project(":yremote-screen"))
    implementation(platform(kit.compose.bom))
    implementation(kit.compose.ui)
    implementation(kit.compose.material3)
    implementation(kit.compose.icons)
    implementation(kit.core.ktx)
    implementation(kit.activity.compose)
}
