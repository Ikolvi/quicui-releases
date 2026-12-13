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
