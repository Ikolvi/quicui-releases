#!/bin/sh
# Installs the QuicUI command-line tool into ~/.quicui/bin.
#   curl -fsSL https://quicui.com/install.sh | sh
set -eu
case "$(uname -s)" in
  Darwin) asset=quicui-macos.tar.gz ;;
  *) echo "QuicUI's command-line tool is available for macOS today (Linux and Windows are coming)." >&2; exit 1 ;;
esac
dir="${QUICUI_HOME:-$HOME/.quicui}/bin"
url="${QUICUI_DOWNLOAD:-https://download.quicui.com}/cli/latest/$asset"   # mirror: github.com/Ikolvi/quicui-releases/releases
mkdir -p "$dir"
tmp=$(mktemp -d)
echo "Downloading $url"
curl -fsSL "$url" -o "$tmp/$asset"
tar -xzf "$tmp/$asset" -C "$tmp"
mv "$tmp/quicui" "$dir/quicui"
chmod +x "$dir/quicui"
rm -rf "$tmp"
echo "Installed $("$dir/quicui" --version 2>/dev/null || echo quicui) to $dir/quicui"
case ":$PATH:" in
  *":$dir:"*) ;;
  *) echo "Add it to your PATH:  echo 'export PATH=\"$dir:\$PATH\"' >> ~/.zshrc && source ~/.zshrc" ;;
esac
echo "Next: quicui login <licence key>  (or quicui trial you@example.com). Docs: https://quicui.com/docs/"
