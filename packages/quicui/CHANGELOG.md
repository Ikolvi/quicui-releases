## 3.4.0 - 2026-12-22

- `QuicUIPreview`: put it around your app and testers can open a preview from a QR code or link
  (`quicui patch --preview`). It asks first, shows the preview from the next start, and lets the tester leave.
  No camera, permission or new dependency. Run `quicui init` again to add the app's preview link, then make a store
  release.
- `QuicUIPreview.open(link)`: for apps that receive links themselves (for example with app_links).
- `QuicUI.setTrack`: leaving a track now drops its patch at the next start.
- Previews, and leaving a track at once, need apps released with a QuicUI CLI newer than 0.1.34.

## 3.3.0 - 2026-12-17

- `QuicUI.installPatchFile(path)`: install a patch the app got its own way (push message, own server, shipped
  file). `quicui patch` writes the file to `.quicui/bundles/`; it is checked exactly like a download.
- `QuicUI.installPatchBytes(bytes)`: the same for a patch held in memory (the body of your own API's download).
- Needs apps released with QuicUI CLI 0.1.24 or later.

## 3.2.0 - 2026-12-14

- `QuicUI.applyOnMinimize` (Android): end the app when it goes to the background with a downloaded patch, so
  reopening it runs the patch. `ApplyOnMinimize.critical` does it for critical patches only.
- `QuicUI.nextPatchCritical`: the downloaded patch was published with `quicui patch --critical`.
- `QuicUI.storeUpdateRequired`: you asked this release's users to install the store update (`quicui store-update`).
- Needs apps released with QuicUI CLI 0.1.17 or later; older engines report false.

## 3.1.1 - 2026-12-13

- Static analysis: braces around a single-line `if` body.

## 3.1.0 - 2026-12-13

- `QuicUI.status`: checking, downloading (with progress), ready, up to date or failed.
- `QuicUI.dropped`: the last patch taken off the device and why (crashed, failed, withdrawn, expired).
- `QuicUI.patchLabel`: release and patch for crash reports (Sentry, Crashlytics).
- `QuicUI.track` / `QuicUI.setTrack()`: follow a test track (`quicui patch --track NAME`).
- These need a store release made with QuicUI CLI 0.1.12 or later; older releases return null.
- README: video.

## 3.0.2 - 2026-12-13

- Declares iOS, macOS, Windows and Linux (no native code; the API talks to the QuicUI engine).
- Static analysis: braces around single-line `if` bodies.

## 3.0.1 - 2026-12-13

- Example app (`example/main.dart`).
- Issue tracker: https://github.com/Ikolvi/quicui-releases/issues

## 3.0.0 - 2026-12-13

A new QuicUI. Patches are built and applied by the QuicUI engine and CLI (`quicui release`, `quicui patch`); this
package is the app's view of the updater. Not compatible with 2.x, which is discontinued.

- `QuicUI.isAvailable`, `currentPatch`, `nextPatch`.
- `QuicUI.update()`: check now; throws `QuicUIUpdateException` with an `UpdateError`.
- `QuicUI.updates`: a stream of patches that are ready for the next launch.
- `QuicUI.restart()`: run a ready patch now (desktop).
