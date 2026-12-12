#!/bin/sh
# Installs the QuicUI command-line tool into ~/.quicui/bin.
#   curl -fsSL https://quicui.com/install.sh | sh
set -eu
case "$(uname -s)-$(uname -m)" in
  Darwin-*) asset=quicui-macos.tar.gz ;;
  Linux-x86_64 | Linux-amd64) asset=quicui-linux-x64.tar.gz ;;
  Linux-aarch64 | Linux-arm64) asset=quicui-linux-arm64.tar.gz ;;
  *) echo "QuicUI's command-line tool is available for macOS and Linux (x64, arm64); on Windows use install.ps1." >&2; exit 1 ;;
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
  *) rc=~/.zshrc; [ "$(uname -s)" = Linux ] && rc=~/.bashrc
     echo "Add it to your PATH:  echo 'export PATH=\"$dir:\$PATH\"' >> $rc && source $rc" ;;
esac
echo "Next: quicui login <licence key>  (or quicui trial you@example.com). Docs: https://quicui.com/docs/"
