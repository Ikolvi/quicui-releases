"""Checks that QuicUI supports a Flutter version on every platform, then writes the Discord post.

  announce.py VERSION OUT_DIR    writes OUT_DIR/payload.json and OUT_DIR/banner.html

Exits 1, writing nothing, when an engine file is missing or quicui.com does not list the version. stdlib only.
"""
import json
import re
import sys
import urllib.request
from pathlib import Path

ICON = "https://app.quicui.com/email-icon.png"
VERSIONS = "https://quicui.com/flutter-versions/"
ENGINE_FILES = [
    *(f"{abi}_release-" for abi in ("arm64_v8a", "armeabi_v7a", "x86_64")),
    *(f"/android-{abi}-release/{host}-x64.zip" for abi in ("arm", "arm64", "x64") for host in ("darwin", "linux", "windows")),
    "/ios-release/artifacts.zip", "/darwin-x64-release/framework.zip", "/darwin-x64-release/gen_snapshot.zip",
    "/linux-x64-release/", "/linux-arm64-release/", "/windows-x64-release/",
]


def get(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "curl/8"}), timeout=30) as r:
        return r.read().decode()


def missing(files):
    return [need for need in ENGINE_FILES if not any(need in f for f in files)]


def payload(v, dart):
    return {
        "username": "QuicUI",
        "avatar_url": ICON,
        "content": f"🎉 **Flutter {v} is supported**",
        "embeds": [{
            "title": f"QuicUI now supports Flutter {v}",
            "url": VERSIONS,
            "description": f"Move your project to Flutter {v} (Dart {dart}), ship it, and patch it the same day.",
            "color": 0x2E5BFF,  # --patch in the website's design tokens
            "fields": [
                {"name": "📱 Phones and tablets", "value": "Android (arm64, arm, x64)\niOS", "inline": True},
                {"name": "💻 Desktop", "value": "macOS (Apple silicon)\nWindows (x64)\nLinux (x64, arm64)", "inline": True},
                {"name": "⬆️ Start using it", "value": f"```\nquicui upgrade\nquicui release\n```The release is built with your project's Flutter version."},
                {"name": "🏪 Already in the store?", "value": "Nothing to redo. `quicui patch` uses the Flutter version each release was built with, so older releases can still be patched."},
                {"name": "🔗 Links", "value": f"[Supported versions]({VERSIONS}) · [Docs](https://docs.quicui.com/) · [Start free](https://app.quicui.com/#/new)"},
            ],
            "image": {"url": "attachment://banner.png"},
            "footer": {"text": "QuicUI is not affiliated with Google or the Flutter team."},
        }],
        "allowed_mentions": {"parse": []},
    }


def main():
    v, out = sys.argv[1], Path(sys.argv[2])
    if not re.fullmatch(r"\d+\.\d+\.\d+", v):
        sys.exit("VERSION must look like 3.50.4")
    if gone := missing(json.loads(get(f"https://engine.quicui.com/quicui-engine-{v}.json"))["files"]):
        sys.exit(f"Flutter {v} is not live on every platform, missing: {', '.join(gone)}")
    if not re.search(rf"\b{re.escape(v)}<span class=\"sr\"[^>]*> \(supported\)", get(VERSIONS)):
        sys.exit(f"{VERSIONS} does not show {v} as supported yet: deploy the site first")
    releases = json.loads(get("https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json"))["releases"]
    dart = next(r["dart_sdk_version"] for r in releases if r["version"] == v and r["channel"] == "stable")
    head, last = v.rsplit(".", 1)
    html = (Path(__file__).parent / "banner.html").read_text(encoding="utf-8")
    for name, value in {"DART": dart, "HEAD": head, "LAST": last}.items():
        html = html.replace(f"@{name}@", value)
    out.mkdir(parents=True, exist_ok=True)
    (out / "banner.html").write_text(html, encoding="utf-8")
    (out / "payload.json").write_text(json.dumps(payload(v, dart), ensure_ascii=False), encoding="utf-8")
    print(f"Flutter {v} (Dart {dart}): every platform live, listed on quicui.com")


assert missing([]) == ENGINE_FILES
if __name__ == "__main__":
    main()
