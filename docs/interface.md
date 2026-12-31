# The interface

The names are Swift's; Kotlin's are the same unless said (`RemoteState.LIVE` for `.live`, and so on). Everything is the main
thread's. A session is observable (`ObservableObject`; Compose state): a page draws from it and calls it.

## Opening

```swift
let session = try RemoteSession(
    grant: RemoteGrant(give: give, platform: platform, host: host),
    name: "Ada's phone", dir: folder, need: [.view, .files], sound: true, toolsOnly: false, stay: true)
```

```kotlin
Engine.start("app_jni")        // once: the library of the app's that has the bridge in it (building.md)
val session = RemoteSession(context, RemoteGrant(give, platform, host), "Ada's phone", folder, need = Yr.PERM_VIEW or Yr.PERM_FS)
```

| | |
|---|---|
| `give` | the `{"msg":"give"}` object the host process made, its bytes as they came. The app does not read it |
| `platform` | the platform's public config (JSON), to go there **by number**: punched through, or relayed. nil: straight only |
| `host` | the address the app reaches that computer at, to go there **straight**, at the give's port. nil: by number only |
| `name` | this device's, seen at the computer |
| `dir` | a folder of the app's for the engine: this device's identity on the platform. Kept, not backed up, not shared |
| `need` | of no use without these: a grant that lets less is refused (`.perms`) and nothing is shown |
| `sound` | the computer's sound is played, when the grant lets it |
| `toolsOnly` | no picture: only the files. The computer need not be allowed to record its screen then. `showPicture()` brings it later |
| `stay` | when another grant is needed the session waits for it (`wantsGrant`) instead of ending |

With both `platform` and `host` it goes by number when the give has one, else straight. It throws when there is nothing to
try: the give is itself a no (the error has its reason), it is not a give, or no way leads there. Everything after that is a
state.

**What a grant lets** is decided when the program asks for it, never by the app: `perms` in its ask. An app asks its program
for what the page in front needs and no more. Looking is always in a grant; browsing the disks (`.files`) and port forwarding are
in it only when the program named them. `granted` says what this session got.

| `RemotePerms`, `Yr.PERM_*` | |
|---|---|
| `.view`, `VIEW` | the picture |
| `.control`, `CONTROL` | the pointer and the keyboard |
| `.clipboard`, `CLIP` | text both ways |
| `.audio`, `AUDIO` | its sound |
| `.put`, `FILE` | files sent into its Downloads |
| `.files`, `FS` | its disks looked through, files moved, renamed, put in the trash: everything its person can reach |

## States

| `state` | |
|---|---|
| `connecting` | on the way, the first time or again after a break. `wantsGrant`: it waits for one |
| `asking` | someone there is asked. Not with a grant |
| `live` | in. `seen`: a picture came; `picture` false: opened for the files only |
| `refused` | a no: `refused` says which, `why` has the computer's own words |
| `closed` | the connection is gone for good, or `close()` |

A grant lets a device in **once**. When the connection breaks, the engine first takes up the session where it was, without
one; when that no longer goes, or the picture is asked for in a session that began without, another is needed: with `stay`,
`wantsGrant` turns true and `regrant(_:)` goes on with a fresh one. What was being moved goes on where it was.

`refused`, when the state is `refused`:

| | why | what helps |
|---|---|---|
| `.grant` | the computer does not know the grant: its host process began anew, or it is another computer | another grant |
| `.expired` | it came too late (libyremote: a minute after it was made) | another grant |
| `.used` | it was used before (or, by number, first opened more than two minutes after it was made) | another grant |
| `.key` | it was made for another device | a grant for this one |
| `.perms` | it lets less than `need` | a grant with more, if the program gives one |
| `.screen` | the computer's system does not let the screen be recorded | its person allows it there; `toolsOnly` works without |
| `.full` | too many are connected there | later |
| `.other` | something else: `why` | |

`refused.another` is true for the first five. `regrant` works after a refusal too.

## The screen

`RemoteScreen(session, words:)` is the picture with all its fingers: tap, drag, two fingers to scroll and to zoom, a long
press for the right button, a pointer (`direct` false) or the finger itself (`direct` true), a mouse, trackpad and keyboard
connected to the device. `keyboard = true` brings the keyboard and the bar of keys over it; `board` which of its pages.
The other parts are for an app that wants more than that: `TouchPad`, `MouseKeys`, `Board` (YRemote uses them), and the
session's own `lookOnly`, `speed`, `quality`, `muted`, `show(display:)`, `sizes()`/`size(_:)`, `windows()`, `desktop()`,
`paste()`, `figures`/`measure()`.

The app says when it leaves the front and comes back, or the picture is decoded for no one:

| | iOS | Android |
|---|---|---|
| to the back | `session.away()` | `session.away()` in `onStop` |
| to the front again, after `s` seconds | `session.back(after: s)` | `session.back(s)` in `onStart` |
| another page in front of the picture | `session.cover(true)`, `false` | the same |
| the network changed | `session.networkChanged()` | the same |
| done | `session.close()` | the same |

## The files

`RemoteFiles` is one session's, made with it; `FilesPage` shows it: places and disks, folders, download, send files or
photos, new folder, rename, trash, and what is being moved, with pause and the questions about a name that is there already.
`session.files` is false when the grant does not let it (the page says so itself).

| | iOS | Android |
|---|---|---|
| downloads go to | `downloads:`, else the app's Documents | `downloads`, a folder in the system's Download folder |
| begin in a folder of the computer's | `folder:` | `folder` |
| copies of picked files, to be cleared at the app's start | `RemoteFiles.uploads` | `RemoteFiles.uploads(context)` |
| send, get without the page | `upload(_:to:)`, `download(_:_:)` | `send(files, to)`, `download(dir, names)` |
| what is moving | `moving`, `busy` | `moving` |
| the end | goes with the session | `close()` |

`RemoteFiles` takes the session's `onFiles` and `onTasks` (Android: `sink` and `onTasks`) for itself; an app with terminals
gives it `onTerminal`.

## The words

The kit has none of its own. `FilesWord` lists each thing the files' pages say, with what it means beside it; the app
answers with a `switch` (`when`) in the language it is in, and one added in a later version does not compile until it has
its word. `BoardWords` is the keyboard's: the names of its pages, *hide*, and the shortcuts.
`examples/ios/Viewer/Words.swift` and `examples/android/.../Words.kt` have all of them in English, to start from.

## What the app's own side needs

**iOS**, in Info.plist: `NSLocalNetworkUsageDescription` when it goes straight to a computer on the same network;
`UIFileSharingEnabled` and `LSSupportsOpeningDocumentsInPlace` for the downloads to be seen in the Files app.

**Android**, in the manifest: `INTERNET`, `ACCESS_NETWORK_STATE`, `VIBRATE`; `requestLegacyExternalStorage="true"` for the
Download folder on Android 10 (`:yremote-files` declares `WRITE_EXTERNAL_STORAGE` up to there, and its page asks the person at the
first download); `configChanges` as in the example, or turning the device ends the page. `:yremote-files` brings a provider,
`<applicationId>.yremote.files`, that lends a downloaded file to the app it is opened with.

## Other ways in

`RemoteSession(open:)` takes a closure that calls the engine itself (`yr_phone_open`, or YRemote's book of computers,
`yremote/viewer/book.h`); on Android `yremote_jni_open` (`android/engine/src/main/c/yremote_jni.h`) from the app's own C.
