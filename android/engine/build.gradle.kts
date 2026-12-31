// Engine, the one object Kotlin reaches libyremote by. The C behind it (src/main/c) is compiled into the app's own library
// (../jni.cmake).
plugins { id("com.android.library") }

android {
    namespace = "best.yai.yremote.engine"
    compileSdk { version = release(37) { minorApiLevel = 1 } }
    defaultConfig {
        minSdk = 26
        consumerProguardFiles("consumer-rules.pro")
    }
}

kotlin { jvmToolchain(21) }
