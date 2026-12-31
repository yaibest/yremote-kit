// The picture, the fingers and the keyboard of one computer looked at.
plugins {
    id("com.android.library")
    id("org.jetbrains.kotlin.plugin.compose")
}

android {
    namespace = "best.yai.yremote.screen"
    compileSdk { version = release(37) { minorApiLevel = 1 } }
    defaultConfig { minSdk = 26 }
    buildFeatures { compose = true }
}

kotlin { jvmToolchain(21) }

dependencies {
    api(project(":yremote-engine"))
    implementation(platform(kit.compose.bom))
    implementation(kit.compose.ui)
    implementation(kit.compose.foundation)
    implementation(kit.compose.icons)
    implementation(kit.core.ktx)
}
