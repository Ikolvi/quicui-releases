# QuicUI releases

Code push for Flutter: send new Dart code, images and fonts to your Android, iOS, macOS, Linux and Windows apps
without a store update.
Website and pricing: https://quicui.com · Docs: https://docs.quicui.com/

This repository holds what you install. QuicUI itself is proprietary; see LICENSE.

## Install the command-line tool

macOS and Linux:

```sh
curl -fsSL https://quicui.com/install.sh | sh
```

Windows (PowerShell):

```powershell
irm https://quicui.com/install.ps1 | iex
```

It installs `quicui` into `~/.quicui/bin` (Windows: `%USERPROFILE%\.quicui\bin`, added to your PATH). On first use, `quicui` fetches its own copy of Flutter (the version
QuicUI's engine is built for) into `~/.quicui/flutter/`, with the QuicUI engine. Your own Flutter installation is
not changed.

## Get started

```sh
quicui login <licence key>          # from your purchase email; or: quicui trial you@example.com
quicui init --app-id com.acme.shop --base-url https://patches.acme.com/shop
quicui release                      # Android; --ios, --macos, --linux or --windows for the others
# ... change your Dart code ...
quicui patch                        # then upload .quicui/public/ to your host
```

## The Dart package

Add it to your app's `pubspec.yaml`:

```yaml
dependencies:
  quicui: ^3.0.0
```

## Support

Found a bug or something that does not work as documented? [Open an issue](https://github.com/Ikolvi/quicui-releases/issues/new/choose)
(public: leave out licence keys, signing keys and private code). Billing, licences and security reports:
support@quicui.com.
