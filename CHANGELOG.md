# Changes

The version is `YREMOTE_KIT_VERSION_*` in `engine/kit.h`; `tools/check.sh` holds the two together. Before 1.0 a minor
version may change the interface; what an app has to do about it is said here.

## 0.1.3 (2026-12-31)

- libyremote 0.3.1 (0.3.0, the files and the ports without the picture, with 0.2.2 in it). Nothing changes for an app.

## 0.1.2 (2026-12-31)

- iOS, `RemoteFiles`: a folder touched in a folder's page is gone into. It was only chosen: the list chose by name, a String,
  and the link's value is a String too, which SwiftUI takes for the choice. The list chooses only while things are picked now.
- libyremote 0.2.2: a folder's list that waited for good now and then (the computer's side).

## 0.1.1 (2026-12-31)

- Android: `look` compares the state member by member, no more with `memcmp` of the whole struct: the bytes between the
  members are not specified, so what had not changed could be told again.
- libyremote 0.2.1.

## 0.1.0 (2026-12-31)

The first: out of YRemote's phone apps, which use it from now on.

- `RemoteScreen` and `RemoteFiles` for iOS 17+, `:yremote-screen` and `:yremote-files` for Android 8+. No words of their
  own, no account, no list of computers.
- In by a one-time grant (libyremote 0.2.0), by number or straight, with every kind of no told apart, and going on with
  another grant after a break.
- The files alone, without the picture.
- `engine/kit.cmake`, `tools/build-engine.sh`: the engine in one library with an app's own that uses libnpf too;
  `tools/one-copy.sh` checks that each is in it once.
- The smallest app on each system, with a test.
