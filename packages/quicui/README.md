<p align="center"><img src="https://raw.githubusercontent.com/Ikolvi/quicui-releases/main/packages/quicui/doc/logo.png" width="96" alt="QuicUI logo"></p>

<h1 align="center">quicui</h1>

<p align="center"><strong>Code push for Flutter: ship Dart code and asset fixes to installed apps without a store release.</strong><br>
Android · iOS · macOS · Linux · Windows. Patches live on your own host. No install limits, ever.</p>

<p align="center">
<a href="https://pub.dev/packages/quicui"><img src="https://img.shields.io/pub/v/quicui.svg?label=pub&color=0175C2" alt="pub version"></a>
<a href="https://pub.dev/packages/quicui/score"><img src="https://img.shields.io/pub/points/quicui?color=2E7D32" alt="pub points"></a>
<img src="https://img.shields.io/badge/platforms-android%20%7C%20ios%20%7C%20macos%20%7C%20linux%20%7C%20windows-5C6BC0" alt="platforms">
<a href="LICENSE"><img src="https://img.shields.io/badge/package%20license-BSD--3-607D8B" alt="license"></a>
<a href="https://quicui.com/discord"><img src="https://img.shields.io/badge/chat-Discord-5865F2" alt="Discord"></a>
</p>

<p align="center">
<a href="https://quicui.com">Website</a> · <a href="https://docs.quicui.com">Docs</a> · <a href="https://app.quicui.com">Dashboard</a> ·
<a href="https://quicui.com/roadmap/">Roadmap</a> · <a href="https://github.com/Ikolvi/quicui-releases">CLI releases</a>
</p>

<p align="center"><img src="https://raw.githubusercontent.com/Ikolvi/quicui-releases/main/packages/quicui/doc/quicui.gif" width="800" alt="A bug ships; quicui patch cuts it out and a cobalt fix snaps onto the grid; every phone in a wall of phones takes the same fix"></p>

[![Flutter Code Push With Assets: Patch Your App Without a Store Update | QuicUI](https://img.youtube.com/vi/ul8hKweGSUM/hqdefault.jpg)](https://youtu.be/ul8hKweGSUM)

▶ [Watch one patch reach a real phone](https://youtu.be/ul8hKweGSUM): Dart code and assets patched together, no store update.

## Why QuicUI

<p align="center"><img src="https://raw.githubusercontent.com/Ikolvi/quicui-releases/main/packages/quicui/doc/hero.png" alt="Ship the fix today, not after review: a patched checkout screen and the updater log verifying and running patch 3"></p>

<p align="center"><img src="https://raw.githubusercontent.com/Ikolvi/quicui-releases/main/packages/quicui/doc/features.png" alt="Everything a fix needs: twelve QuicUI features"></p>

| Feature | What you get |
|---|---|
| **Code and assets in one patch** | Change Dart code, images, JSON, fonts and new icons together. Turn off a broken feature with a signed asset. |
| **All five platforms** | Android, iOS, macOS, Linux and Windows from one CLI and one package. |
| **Your host, your data** | Patches are static files on any host or CDN you own. QuicUI never sees your code, and apps send no device ids. |
| **No install limits** | Patches are unlimited; installs are never counted or billed. |
| **Full speed where it counts** | Android, Linux and Windows run the whole patch natively. On iOS and macOS only the functions you changed run in an interpreter; the rest stays native. |
| **Signed twice** | A phone runs a patch only with your signature and QuicUI's licence signature for your app. Your signing key can be rotated with no device left behind. |
| **Safe by default** | A patch that crashes at start rolls back to the last good one. On Android 11+ the phone also tells a crash from a swipe, and drops a patch that keeps crashing in its first seconds. |
| **Rollout control** | Staged rollout by stable device buckets, test tracks with promote, withdraw, expiry dates, and `guard`, which withdraws a bad patch by itself. |
| **Reach users fast** | Critical patches, apply when the user leaves the app (Android), run a new patch in the very launch that finds it, and ask a release's users to update from the store. |
| **Deliver it your way** | Every patch is also one file: install it from your own API or a push message, checked like a download. |
| **Built for teams and AI** | Teams with roles, passkeys and 2FA in the dashboard; a GitHub Action and Codemagic steps; every CLI command is an MCP tool for coding agents. |
| **No surprises** | `quicui patch` refuses native changes, shows a dry run (size, interpreted functions), and symbolizes crash traces of patched code. |

## How it works

<p align="center"><img src="https://raw.githubusercontent.com/Ikolvi/quicui-releases/main/packages/quicui/doc/flow.png" alt="You patch, your host serves it, the phone verifies and runs it; a crash rolls back"></p>

1. **`quicui release`** builds your app with the QuicUI engine. Ship it to the stores as usual.
2. **`quicui patch`** builds your changed Dart code and assets, diffs them against the release and signs the patch.
   Upload `.quicui/public/` to your host.
3. **Every launch** the app checks your host, verifies both signatures, downloads in the background and runs the
   patch from the next launch.

<p align="center"><img src="https://raw.githubusercontent.com/Ikolvi/quicui-releases/main/packages/quicui/doc/control.png" alt="Staged rollout from 10% to everyone, test tracks, guard, withdraw and expiry"></p>

**This package** is optional: patches work without it. It lets your app see and steer them (which patch runs,
progress, rollbacks, tracks, critical patches, delivering patches yourself). It works only in apps built with
`quicui release`; in debug runs and on stock Flutter every call returns null and nothing throws, so the same code
runs everywhere.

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

<p align="center"><img src="https://raw.githubusercontent.com/Ikolvi/quicui-releases/main/packages/quicui/doc/package.png" alt="The quicui package: Dart API calls beside a phone showing a download progress sheet"></p>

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
QuicUI.setTrack('qa');   // null: back to the main track (from the next start)
```

A patch tested on a track goes to everyone unchanged with `quicui promote N --from qa`. To have a new patch run in the
same launch that finds it, add `start_wait: 2` (seconds, at most 10) to `quicui.yaml` before the store release.

### Previews for testers

Show testers a fix before your users get it. `quicui patch --preview` prints a link and a QR code; the tester scans it
with the phone's camera, taps "Open in app" and agrees. The preview shows the next time the app starts and ends by
itself (after 7 days, or `--expires`). Opening the same link again offers to leave it.

```dart
void main() => runApp(const QuicUIPreview(child: MyApp()));   // around your whole app
```

Run `quicui init` with your app id and base URL again: it adds the app's own link to AndroidManifest.xml and
Info.plist. Then make a store release. While the app runs, and always on iOS, the link never reaches your router. Handle
these cases yourself:

- Android, when the link starts the app: Flutter gives every router the link as the first route, and no code can change
  that. The app opens at `/` under the question, also when go_router's `initialLocation` is another page. If your own
  `onGenerateRoute` shows a "not found" page, return null there for names that start with `quicui-`.
- Your app receives links with a package such as app_links, or you turned Flutter's deep linking off: pass each link to
  `QuicUIPreview.open(link)` first, and ignore the link if it returns true.

Anyone with the link can see the preview, so put no secrets in it. A preview shows a fix to testers early; it is not a
way to hide a feature from store review. Details: https://docs.quicui.com/#qr-preview

### Apply when minimized, critical patches, store updates

```dart
// Android: end the app when the user leaves it while a patch waits; reopening it runs the patch.
QuicUI.applyOnMinimize = ApplyOnMinimize.always;   // or .critical: only `quicui patch --critical`

if (QuicUI.nextPatchCritical) showRestartPrompt();     // a critical patch is downloaded
if (QuicUI.storeUpdateRequired) showUpdateScreen();    // you ran `quicui store-update` for this release
```

In-memory state is lost when the app ends: turn it `ApplyOnMinimize.off` around photo pickers, camera or browser
sign-in. Not for add-to-app apps: leaving a Flutter screen for a native one would close the host app. These need apps released with QuicUI CLI 0.1.17 or later. Details: https://docs.quicui.com/#minimize

### Deliver patches yourself

`quicui patch` also writes each patch as one file to `.quicui/bundles/`. Send it any way you like (a push message
that names it, your own API, a file shipped with a feature) and install it; it is checked exactly like a download
(your signature, licence, release, patch number, withdrawals, staged rollout).

```dart
final next = await QuicUI.installPatchFile(path);           // a file on the device
final next2 = await QuicUI.installPatchBytes(response.bodyBytes);   // a download from your own API
```

Both return the patch the next launch runs, or null if the device already has it or a newer one. These need apps
released with QuicUI CLI 0.1.24 or later. Details: https://docs.quicui.com/#deliver

### Everything at a glance

| API | What it does | Release made with |
|---|---|---|
| `isAvailable` | Running on the QuicUI engine (false in debug runs) | any |
| `currentPatch`, `nextPatch` | The patch this launch runs; a downloaded one for the next launch | any |
| `update()` | Check now; calls during a check share it | any |
| `updates` | Patch numbers as they become ready | any |
| `restart()` | Desktop: restart into the ready patch | any |
| `status` | Checking, downloading (progress), ready, up to date, failed | CLI 0.1.12+ |
| `dropped` | The last patch taken off the device, and why | CLI 0.1.12+ |
| `patchLabel` | `<release>+<patch>` for crash reports | CLI 0.1.12+ |
| `track`, `setTrack()` | Follow a test track | CLI 0.1.12+ |
| `QuicUIPreview` | Testers open a preview from a QR code or link | newer than CLI 0.1.34 |
| `applyOnMinimize` | Android: apply a waiting patch when the user leaves the app | CLI 0.1.17+ |
| `nextPatchCritical` | The downloaded patch is critical | CLI 0.1.17+ |
| `storeUpdateRequired` | You asked this release's users to update from the store | CLI 0.1.17+ |
| `installPatchFile()`, `installPatchBytes()` | Install a patch your app delivered itself | CLI 0.1.24+ |

With an older release a newer call returns null, false or an empty stream; nothing throws, except the install calls,
which throw `QuicUIUpdateException(UpdateError.unknown)` so a skipped install is never silent.

## Help

Questions, ideas or a bug: join the [QuicUI Discord](https://quicui.com/discord), or open an issue on
[GitHub](https://github.com/Ikolvi/quicui-releases/issues).

## License

This package: BSD-3-Clause (see LICENSE). The QuicUI CLI and engine: [QuicUI Terms](https://quicui.com/terms/).
