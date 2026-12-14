<p align="center"><img src="https://raw.githubusercontent.com/Ikolvi/quicui-releases/main/packages/quicui/doc/logo.png" width="96" alt="QuicUI logo"></p>

# quicui

[Website](https://quicui.com) · [Docs](https://docs.quicui.com) · [Dashboard](https://app.quicui.com) ·
[CLI releases](https://github.com/Ikolvi/quicui-releases) · [Discord](https://quicui.com/discord)

Code push for Flutter apps built with [QuicUI](https://quicui.com): ship Dart fixes to installed apps without a store
release.

[![Flutter Code Push With Assets: Patch Your App Without a Store Update | QuicUI](https://img.youtube.com/vi/ul8hKweGSUM/hqdefault.jpg)](https://youtu.be/ul8hKweGSUM)

▶ [Flutter Code Push With Assets: Patch Your App Without a Store Update | QuicUI](https://youtu.be/ul8hKweGSUM): Dart code and assets patched together on a real phone, no store update.

Patches download and install by themselves at each launch, so the app needs no code for that. This package tells the
app which patch runs, checks again on demand, and reports when a new patch is ready.

It works only in apps built with `quicui release` (the QuicUI engine). In debug runs and on stock Flutter every
call returns null and nothing throws. Setup and the CLI: [docs.quicui.com](https://docs.quicui.com).

## Install

The package is the app side. Releases and patches are made with the QuicUI CLI, installed once per machine:

```sh
curl -fsSL https://quicui.com/install.sh | sh                 # macOS, Linux
irm https://quicui.com/install.ps1 | iex                      # Windows (PowerShell)
```

Then, in your app:

```sh
flutter pub add quicui
quicui init --app-id com.acme.shop --base-url https://acme-patches.pages.dev   # once per app
quicui release          # build and ship to the store as usual (--ios, --aab, --macos, --linux, --windows)
quicui patch            # later: a Dart fix, live on installed apps
```

## Use

```dart
import 'package:quicui/quicui.dart';

// Which patch this launch runs (null = the release as shipped).
final patch = QuicUI.currentPatch;

// Check now, e.g. on app resume. Returns the patch the next launch runs, or null.
try {
  final next = await QuicUI.update();
} on QuicUIUpdateException catch (e) {
  // e.error: network, disk, verification, licence or unknown. The app keeps its current code.
}

// Tell the user when a patch is ready.
QuicUI.updates.listen((n) => showSnackBar('Update ready: restart to apply'));

// Desktop: run the ready patch now.
await QuicUI.restart();
```

Patch notes need no API: a patch is new Dart code, so keep the text in a constant and change it with the patch.

### Progress, rollbacks, crash reports and test tracks

These need a store release made with QuicUI CLI 0.1.12 or later (its engine); with older releases they return null,
false or an empty stream.

```dart
// Your own update screen: checking, downloading (with progress), ready, up to date, failed.
QuicUI.status.listen((s) {
  if (s.phase == UpdatePhase.downloading) progressBar.value = s.progress;
});

// Was a patch taken off this device, and why? crashed, failed, withdrawn or expired.
final d = QuicUI.dropped;
if (d != null) log('patch ${d.patch} dropped: ${d.reason.name}');

// Tag crash reports with the exact code that ran ("<release>+<patch>").
Sentry.configureScope((scope) => scope.setTag('quicui', QuicUI.patchLabel ?? 'none'));

// Testers: follow a track (patches published with `quicui patch --track qa`).
QuicUI.setTrack('qa');   // null: back to the main track
```

A patch tested on a track goes to everyone unchanged with `quicui promote N --from qa`. To have a new patch run in the
same launch that finds it, add `start_wait: 2` (seconds, at most 10) to `quicui.yaml` before the store release.

### Apply when minimized, critical patches, store updates

```dart
// Android: end the app when the user leaves it while a patch waits; reopening it runs the patch.
QuicUI.applyOnMinimize = ApplyOnMinimize.always;   // or .critical: only `quicui patch --critical`

if (QuicUI.nextPatchCritical) showRestartPrompt();     // a critical patch is downloaded
if (QuicUI.storeUpdateRequired) showUpdateScreen();    // you ran `quicui store-update` for this release
```

In-memory state is lost when the app ends: turn it `ApplyOnMinimize.off` around photo pickers, camera or browser
sign-in. Not for add-to-app apps: leaving a Flutter screen for a native one would close the host app. These need apps released with QuicUI CLI 0.1.17 or later. Details: https://docs.quicui.com/#minimize

## Help

Questions, ideas or a bug: join the [QuicUI Discord](https://quicui.com/discord), or open an issue on
[GitHub](https://github.com/Ikolvi/quicui-releases/issues).

## License

This package: BSD-3-Clause (see LICENSE). The QuicUI CLI and engine: [QuicUI Terms](https://quicui.com/terms/).
