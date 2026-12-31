// The smallest app with the kit (docs/interface.md):
//   tools/build-engine.sh --ident examples/ident.c --out build-engine android && (cd examples/android && ./gradlew :app:assembleDebug)
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
    }
    versionCatalogs { create("kit") { from(files("../../android/kit.versions.toml")) } }
}
rootProject.name = "kitviewer"
include(":app", ":uitest")
for (m in listOf("engine", "screen", "files")) {
    include(":yremote-$m")
    project(":yremote-$m").projectDir = file("../../android/$m")
}
