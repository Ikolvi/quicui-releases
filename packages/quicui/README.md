<p align="center"><img src="https://raw.githubusercontent.com/Ikolvi/quicui-releases/main/packages/quicui/doc/logo.png" width="96" alt="QuicUI logo"></p>

# quicui

[Website](https://quicui.com) · [Docs](https://docs.quicui.com) · [Dashboard](https://app.quicui.com) ·
[CLI releases](https://github.com/Ikolvi/quicui-releases)

Code push for Flutter apps built with [QuicUI](https://quicui.com): ship Dart fixes to installed apps without a store
release.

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
quicui release --android# build and ship to the store as usual
quicui patch --android  # later: a Dart fix, live on installed apps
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

## License

This package: BSD-3-Clause (see LICENSE). The QuicUI CLI and engine: [QuicUI Terms](https://quicui.com/terms/).
