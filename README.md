# QuicUI releases

Code push for Flutter: send new Dart code, images and fonts to your Android and iOS apps without a store update.
Website and pricing: https://quicui.com · Docs: https://quicui.com/docs/

This repository holds what you install. QuicUI itself is proprietary; see LICENSE.

## Install the command-line tool (macOS)

```sh
curl -fsSL https://raw.githubusercontent.com/Ikolvi/quicui-releases/main/install.sh | sh
```

It installs `quicui` into `~/.quicui/bin`. On first use, `quicui` fetches its own copy of Flutter (the version
QuicUI's engine is built for) into `~/.quicui/flutter/`, with the QuicUI engine. Your own Flutter installation is
not changed.

## Get started

```sh
quicui login <licence key>          # from your purchase email; or: quicui trial you@example.com
quicui init --app-id com.acme.shop --base-url https://patches.acme.com/shop
quicui release                      # Android; quicui release --ios for iOS
# ... change your Dart code ...
quicui patch                        # then upload .quicui/public/ to your host
```

## The Dart package

Add it to your app's `pubspec.yaml`:

```yaml
dependencies:
  quicui:
    git:
      url: https://github.com/Ikolvi/quicui-releases.git
      path: packages/quicui
```

## Support

support@quicui.com
