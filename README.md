# yremote-kit

A remote computer's screen and files in an iPhone, iPad or Android app: the picture with its fingers, pointer and keyboard
as one view, and pages to look through the computer's disks and move files both ways. The engine under it is
[libyremote](https://github.com/yaibest/libyremote) (C99): hardware decoding, and sessions that are end-to-end encrypted,
straight or through a relay ([libnpf](https://github.com/yaibest/libnpf)).

For an app whose own program runs at the computer already and trusts this device: the program has a **one-time grant** made
([libyremote's docs/grants.md](https://github.com/yaibest/libyremote/blob/main/docs/grants.md)), hands it to the app over
the app's own channel, and the app goes in with it. No account, no list of computers, no password, and no words: every text
is the app's to give. [YRemote](https://github.com/yaibest/yremote) is built on it too, with all of those of its own.

| | iOS 17+ | Android 8+ (API 26) |
|---|---|---|
| the screen | `RemoteScreen` (SwiftUI, UIKit) | `:yremote-screen` (Compose) |
| the files | `RemoteFiles` | `:yremote-files` |
| the engine | `YRemoteEngine.xcframework` | `libyremote_engine.a`, linked into the app's own library |

```swift
let session = try RemoteSession(grant: RemoteGrant(give: give, platform: config), name: UIDevice.current.name, dir: dir)
RemoteScreen(session, words: boardWords)
FilesPage(files: RemoteFiles(session, words: filesWords), session: session, name: session.hostName) { close() }
```

- [docs/interface.md](docs/interface.md): opening a session, its states, every kind of no, the files, the words, what the
  app's own manifest needs
- [docs/building.md](docs/building.md): the engine, the Xcode and Gradle sides, and an app that has libnpf already (one copy
  of it, not two)
- [examples/](examples/): the smallest app on each system, with a test that looks, taps and moves a file

## Trying it

libyremote and the libraries it needs are looked for beside this folder, as in a program's `third_party/`; alone, they are
fetched at the commits of `deps.lock`:

```
tools/fetch-deps.sh
tools/build.sh                       the engine for both systems, and both examples (ios, android: one of them)
```

It takes a Mac with Xcode, XcodeGen and CMake for iOS; the Android SDK, NDK r28 and JDK 21 for Android. To connect the
examples somewhere, `examples/grant-server.py` stands for the app's program: it runs a host that takes one-time grants only
and gives them out on 127.0.0.1. YRemote's `tools/lab/kit-check.sh` does all of it with a drawn screen and runs the tests.

## Licence

Apache-2.0. What an app that uses it ships of others is in [THIRD-PARTY-LICENSES.txt](THIRD-PARTY-LICENSES.txt).
