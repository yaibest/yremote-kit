# Building an app with it

An app has **one** static library with everything native in it. `tools/build-engine.sh` builds it, once for each system and
processor, and stops when a symbol is in it twice (`tools/one-copy.sh`). Two libraries that each have libnpf in them would
link or not depending on the order, and run with two of everything it keeps globally; so nothing here is shipped prebuilt.

## The folders

```
third_party/
  yremote-kit/   libyremote/                        side by side; else --lib
  libnpf/  ybase/  libuv/  yyjson/  monocypher/     beside them; else --deps
```

`deps.lock` has the commit of libyremote this version was tested with; libyremote's own has the others'.

## Who it is

The engine asks the program for its name (`yr_ident`) and ybase for its (`YB_APP`): a C file of the app's defines both,
`examples/ident.c` with the app's names in it. An app whose own library has ybase defines `YB_APP` there already and leaves
it out here.

## An app with no C library that shares anything with it

```
third_party/yremote-kit/tools/build-engine.sh --ident app/ident.c --out build/engine
```

gives `build/engine/out/YRemoteEngine.xcframework` and `build/engine/out/android/<abi>/libyremote_engine.a`.

## An app that uses libnpf, ybase, libuv… itself

Both are built in one CMake project of the app's, with the app's own targets for what they share. The kit builds none of
them then:

```cmake
cmake_minimum_required(VERSION 3.20)
if(CMAKE_SYSTEM_NAME STREQUAL "iOS")
    project(app C OBJC)
else()
    project(app C)
endif()
add_subdirectory(client)                                  # the app's: makes uv_a, yyjson, ybase, yos_files, monocypher, npf_common
include(third_party/yremote-kit/engine/kit.cmake)
yremote_kit(yremote_kit IDENT ident.c ZSTD my_zstd)       # ZSTD: only when the app has a zstd of its own
```

```
build-engine.sh --source . --target app_client --target yremote_kit --out build/engine --name App --module AppClient=client/app_client.h
```

- The names are the targets' that libyremote looks for; an app that calls its own otherwise adds an `ALIAS` for each. mbedtls
  comes with libnpf, so there is one of it too.
- **One version for both.** libyremote says the oldest it takes (CMake stops with it); take the newer of the two commits.
- The Swift modules are in the same xcframework: `import YRemoteEngine` for the kit, `import AppClient` for the app's own header.
- On Android both are in `libyremote_engine.a`, and in the app's one `.so` (below).
- `yremote_kit_start()` sets the engine's identity only. What the app's library does at its own start it goes on doing.

## Xcode

With XcodeGen; `examples/ios/project.yml` is a whole one.

```yaml
include:
  - path: third_party/yremote-kit/ios/kit.yml
    relativePaths: true
targets:
  RemoteScreen:
    dependencies:
      - framework: build/engine/out/YRemoteEngine.xcframework
        embed: false
  App:
    dependencies:
      - target: RemoteScreen
      - target: RemoteFiles
      # and the system's frameworks of kit.yml
```

Without XcodeGen: two static framework targets with the sources of `ios/RemoteScreen` and `ios/RemoteFiles`, the second
depending on the first, the first on the xcframework. The app links the xcframework through them, once: a second one with
its own libraries in it is what this page is about.

## Gradle

`examples/android` is a whole one. In `settings.gradle.kts` the modules, by these names (they refer to each other by them), and their versions:

```kotlin
dependencyResolutionManagement {
    versionCatalogs { create("kit") { from(files("third_party/yremote-kit/android/kit.versions.toml")) } }
}
for (m in listOf("engine", "screen", "files")) {
    include(":yremote-$m")
    project(":yremote-$m").projectDir = file("third_party/yremote-kit/android/$m")
}
```

The Android and Compose plugins' versions are the app's (the example's `build.gradle.kts` has the ones tested). The app's
`CMakeLists.txt`:

```cmake
include(${KIT}/android/jni.cmake)
add_library(app_jni SHARED my_jni.c)
yremote_kit_jni(app_jni ENGINE ${CMAKE_SOURCE_DIR}/../build/engine/out/android)
```

The bridge has to be told of the virtual machine when the library is loaded. An app with no `JNI_OnLoad` adds `ONLOAD`; one
that has its own calls `yremote_jni_load(vm)` (`yremote_jni.h`) in it. Then `Engine.start("app_jni")`, once, before anything
else of the kit's: it loads that library, or finds it loaded.

A release build that shrinks needs nothing added: `:yremote-engine` brings its rules.
