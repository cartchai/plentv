# vlc_player fork (PlenTV 1.6.60-test1)

Vendored copy of [`vlc_player`](https://pub.dev/packages/vlc_player)
**2.1.2** (upstream repo: https://github.com/lingjhf/vlc_player), kept
in-repo so the one change below survives `flutter pub get`.

## The only change vs upstream 2.1.2

`android/build.gradle.kts`: `minSdk = 29` → `minSdk = 24`.

Upstream 2.0.0+ requires Android `minSdk 29`. The app's floor is
`minSdk = 25` and the Fire Stick 4K Max is API 28 — shipping the
plugin as published would drop the Fire Stick from the app (or force
the whole app's minSdk up). `vlc_player` 3.1.0 cannot be used instead:
it requires Flutter ≥ 3.50.1 and the app is on Flutter 3.47.9.

## Why 24 is safe (verified, not assumed)

- The only API-gated call in the plugin's Kotlin is `PixelCopy`
  (`VlcPlayerPlatformView.kt`, the `takeSnapshot()` path), which is
  API 24. There are no `SDK_INT` checks and no other
  `VERSION_CODES` references anywhere in `android/src/main`.
- The native library the plugin ships, `org.videolan.android:libvlc-all:3.7.0`,
  declares `minSdkVersion="17"` in its own AAR manifest (verified
  against the published AAR), so lowering the plugin's minSdk cannot
  trip the manifest merger.
- This is the same move the skystream fork made (their `FORK.md` §5).

## What this fork does NOT change

- Still pins libVLC 3.7.0 (`libvlc-all:3.7.0`).
- Still UA-only headers: the plugin maps `httpHeaders` to
  `:http-header=` media options, which is not a libVLC option and is
  silently dropped — only `:http-user-agent=` (a real libVLC option,
  passed as a LibVLC instance option) reaches the server. The
  mini-player VLC wrapper (`lib/mpv/player/platform/player_vlc.dart`)
  sends the User-Agent that way and passes the rest of the headers
  through knowing they are dropped; see the test-build report.
- The Dart API, the iOS/macOS/Windows/Linux code, and the tests are
  upstream-untouched. The upstream `example/` demo app was deleted
  from this fork: it is a separate package whose `integration_test`
  dependency is not resolvable from the app root, so a full-repo
  `flutter analyze` failed on it (21 errors, all inside `example/`);
  it is not part of the plugin's function.

## Updating

To re-vendor a newer upstream 2.x: replace this directory with the
new tarball, re-apply the minSdk line above, and re-check the Kotlin
for API-gated calls (`grep -rn "SDK_INT\|VERSION_CODES" android/src/main`).
Do NOT take a 3.x release without also moving the app to Flutter ≥ 3.50.1.
