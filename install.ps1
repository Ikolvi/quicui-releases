# Installs the QuicUI command-line tool into ~\.quicui\bin (Windows x64).
#   irm https://quicui.com/install.ps1 | iex
& {
  $ErrorActionPreference = "Stop"
  $quicuiHome = if ($env:QUICUI_HOME) { $env:QUICUI_HOME } else { Join-Path $HOME ".quicui" }
  $dir = Join-Path $quicuiHome "bin"
  $base = if ($env:QUICUI_DOWNLOAD) { $env:QUICUI_DOWNLOAD } else { "https://download.quicui.com" }
  $url = "$base/cli/latest/quicui-windows.zip"   # mirror: github.com/Ikolvi/quicui-releases/releases
  # Windows PowerShell 5.1 may not offer TLS 1.2 by default.
  [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
  New-Item -ItemType Directory -Force $dir | Out-Null
  $tmp = Join-Path ([IO.Path]::GetTempPath()) ("quicui-" + [guid]::NewGuid())
  New-Item -ItemType Directory $tmp | Out-Null
  try {
    Write-Host "Downloading $url"
    Invoke-WebRequest $url -OutFile "$tmp\quicui-windows.zip" -UseBasicParsing
    Expand-Archive "$tmp\quicui-windows.zip" $tmp -Force
    Move-Item "$tmp\quicui.exe" "$dir\quicui.exe" -Force
  } finally {
    Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
  }
  Write-Host "Installed $(& "$dir\quicui.exe" --version) to $dir\quicui.exe"
  $userPath = [Environment]::GetEnvironmentVariable("Path", "User")
  if (-not (($userPath -split ";") -contains $dir)) {
    [Environment]::SetEnvironmentVariable("Path", (($userPath, $dir) | Where-Object { $_ }) -join ";", "User")
    Write-Host "Added $dir to your PATH (new terminals)."
  }
  if (-not (($env:Path -split ";") -contains $dir)) { $env:Path = "$env:Path;$dir" }
  Write-Host "Next: quicui login <licence key>  (or quicui trial you@example.com). Docs: https://docs.quicui.com/"
}
