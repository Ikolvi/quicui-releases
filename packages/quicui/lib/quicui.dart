/// QuicUI code push.
///
/// Patches download and install by themselves at each launch; nothing needs to be called
/// for that. This API reports which patch runs, can check again on demand, and tells the app
/// when a new patch is ready (it runs from the next launch). On desktop, [QuicUI.restart] runs it now.
///
/// Patch notes need no API: a patch is new Dart code, so keep the text in a constant and change it
/// with the patch:
///
/// ```dart
/// const whatsNew = 'Faster search, fixed the login button.';
/// if (QuicUI.currentPatch != null) showWhatsNew(whatsNew);
/// ```
library;

import 'dart:async';
import 'dart:ffi';
import 'dart:io' show Platform, Process, ProcessStartMode, exit;
import 'dart:isolate';

/// Why an update check failed.
enum UpdateError {
  /// No connection, timeout, or the server answered with an error.
  network,

  /// The patch could not be written to the device's storage.
  disk,

  /// The download did not match its signature (wrong key, damaged or tampered file).
  verification,

  /// The patch is not signed by the QuicUI licence server for this app.
  licence,

  /// Anything else.
  unknown,
}

/// Thrown by [QuicUI.update] when the check fails. The app keeps running the code it has.
class QuicUIUpdateException implements Exception {
  const QuicUIUpdateException(this.error);

  final UpdateError error;

  @override
  String toString() => 'QuicUIUpdateException(${error.name})';
}

/// Status and control of the QuicUI updater.
abstract final class QuicUI {
  static final DynamicLibrary? _lib = _open();

  static DynamicLibrary? _open() {
    try {
      final lib = Platform.isAndroid
          ? DynamicLibrary.open('libflutter.so')
          : DynamicLibrary.process();
      return lib.providesSymbol('quicui_api_current_patch') ? lib : null;
    } on Object {
      return null;
    }
  }

  static int _raw(String symbol) =>
      _lib!.lookupFunction<Int64 Function(), int Function()>(symbol)();

  static int? _call(String symbol) {
    if (_lib == null) return null;
    final n = _raw(symbol);
    return n < 0 ? null : n;
  }

  /// Whether the app runs on the QuicUI engine (built with `quicui release`).
  /// False in debug runs and on stock Flutter.
  static bool get isAvailable => _lib != null;

  /// The patch this launch runs, or null when it runs the release as shipped.
  static int? get currentPatch => _call('quicui_api_current_patch');

  /// A downloaded patch that the next launch will run, or null.
  static int? get nextPatch => _call('quicui_api_next_patch');

  static Future<int?>? _pending;

  /// Checks for a new patch now and downloads it. Returns the patch the next launch will run,
  /// or null if there is nothing new (always null without the QuicUI engine).
  ///
  /// Calls made while a check runs (including the one at launch) wait for it and get its
  /// result; nothing is downloaded twice. Throws [QuicUIUpdateException] if the check fails.
  ///
  /// Each call is a network request (plus a download when there is a new patch): call it on app
  /// resume or a user action, not in a loop. Every launch already checks once by itself. A download
  /// cut short (app suspended, connection lost) leaves nothing behind and is retried on the next check.
  static Future<int?> update() =>
      _pending ??= _update().whenComplete(() => _pending = null);

  static Future<int?> _update() async {
    if (!isAvailable) return null;
    return _result(await Isolate.run(() => _raw('quicui_api_update')));
  }

  /// Restarts the app now, so a downloaded patch ([nextPatch]) runs. Desktop only (Windows, Linux,
  /// macOS); returns false elsewhere: iOS does not allow it, Android is not supported yet.
  /// Unsaved state is lost: call it when the user agrees (for example a "Restart to update" button).
  static Future<bool> restart() async {
    if (!(Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      return false;
    }
    // QUICUI_RESTART: the new copy's updater waits for this one to exit (while another copy runs, a launch
    // keeps the running patch). shortcut: no app arguments are passed on; add them if an app needs its own.
    await Process.start(
      Platform.resolvedExecutable,
      const [],
      mode: ProcessStartMode.detached,
      environment: const {'QUICUI_RESTART': '1'},
    );
    exit(0);
  }

  /// Patch numbers as they become ready, from the launch's own check and from [update].
  /// A new event means: restart the app to run the new patch.
  /// Patches staged before you listen are not repeated: read [nextPatch] for those.
  static Stream<int> get updates => _updates.stream;

  static final StreamController<int> _updates = StreamController<int>.broadcast(
    onListen: _watchLaunch,
  );
  static bool _watching = false;
  static int? _announced;

  static void _watchLaunch() {
    if (_watching || !isAvailable) return;
    _watching = true;
    Isolate.run(() => _raw('quicui_api_launch_result')).then((n) {
      // A failed launch check is only logged; the app asks again with update().
      if (n > 0) _announce(n);
    });
  }

  static void _announce(int n) {
    // update() joined the launch check: one event per patch
    if (_announced == n) return;
    _announced = n;
    _updates.add(n);
  }

  /// Maps the updater's code: n > 0 patch staged, 0 nothing new, < 0 error.
  static int? _result(int code) {
    if (code > 0) {
      _announce(code);
      return code;
    }
    if (code == 0) return null;
    throw QuicUIUpdateException(switch (code) {
      -1 => UpdateError.network,
      -2 => UpdateError.disk,
      -3 => UpdateError.verification,
      -4 => UpdateError.licence,
      _ => UpdateError.unknown,
    });
  }
}

/// Flutter's plugin hook on iOS, macOS, Windows and Linux: nothing to register there, the API above
/// talks to the QuicUI engine directly. Not for apps to call.
abstract final class QuicUIPlugin {
  static void registerWith() {}
}
