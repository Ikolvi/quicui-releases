# QuicUI releases

Code push for Flutter: send new Dart code, images and fonts to your Android, iOS, macOS, Linux and Windows apps
without a store update.
Website and pricing: https://quicui.com · Docs: https://docs.quicui.com/ · Discord: https://quicui.com/discord

[![Flutter Code Push With Assets: Patch Your App Without a Store Update | QuicUI](https://img.youtube.com/vi/ul8hKweGSUM/hqdefault.jpg)](https://youtu.be/ul8hKweGSUM)

**▶ [Flutter Code Push With Assets: Patch Your App Without a Store Update | QuicUI](https://youtu.be/ul8hKweGSUM)** (1:29): one command patches the app already on your users' phones,
Dart code and assets together. Tend, our demo app, goes from summer to winter with one patch and no new store build.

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
quicui login <licence key>          # from your purchase email; free 14-day trial: https://app.quicui.com/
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

## GitHub Actions

```yaml
- uses: Ikolvi/quicui-releases@main      # installs the CLI, your licence and signing key
  with:
    licence: ${{ secrets.QUICUI_LICENSE }}
    signing-key: ${{ secrets.QUICUI_SIGNING_KEY }}
- run: quicui patch                      # then upload .quicui/public/ and run quicui check
```

More (Codemagic, automatic rollout stop): https://docs.quicui.com/#ci

## Support

Questions and help from the team and other users: the [QuicUI Discord](https://quicui.com/discord).

Found a bug or something that does not work as documented? [Open an issue](https://github.com/Ikolvi/quicui-releases/issues/new/choose)
(public: leave out licence keys, signing keys and private code). Billing, licences and security reports:
support@quicui.com.
